;;;; Syntrava native workspace. All persistence operations go through the worker.
(defpackage #:syntrava/desktop
  (:use #:cl)
  (:export #:main #:run-workspace))
(in-package #:syntrava/desktop)

(defstruct workspace-ui
  writer rail-toggle rail body title subtitle reader composer status
  project-button session-button new-project new-session send rename-entry rename-project rename-session
  current-project current-session projects sessions
  (pending (make-hash-table))
  (draft-generation 0)
  ready-p failed-p transition rendering-p)

(defvar *ui* nil)
(defvar *smoke* nil)
(defvar *smoke-passed* nil)
(defvar *smoke-failed* nil)
(defvar *smoke-stage* nil)
(defvar *application* nil)
(defparameter *smoke-draft* "Persistent Unicode draft: café · λ")

(defun vertical (&optional (spacing 8))
  (gtk:make-box :orientation gtk:+orientation-vertical+ :spacing spacing))

(defun horizontal (&optional (spacing 8))
  (gtk:make-box :orientation gtk:+orientation-horizontal+ :spacing spacing))

(defun label (text &optional class)
  (let ((widget (gtk:make-label :str text)))
    (setf (gtk:label-xalign widget) 0.0
          (gtk:label-wrap-p widget) t
          (gtk:label-selectable-p widget) t)
    (when class (gtk:widget-add-css-class widget class))
    widget))

(defun append-widgets (box &rest widgets)
  (dolist (widget widgets box) (gtk:box-append box widget)))

(defun scroll (child)
  (let ((widget (gtk:make-scrolled-window)))
    (setf (gtk:scrolled-window-child widget) child
          (gtk:widget-hexpand-p widget) t
          (gtk:widget-vexpand-p widget) t)
    widget))

(defun set-status (ui text)
  (setf (gtk:label-text (workspace-ui-status ui)) text))

(defun submit (ui command args action)
  (handler-case
      (let ((id (apply #'syntrava/workspace-worker:submit-command
                       (workspace-ui-writer ui) command args)))
        (setf (gethash id (workspace-ui-pending ui)) action)
        id)
    (syntrava/workspace-worker:writer-unavailable ()
      (set-status ui "Storage busy or unavailable · change not confirmed")
      nil)
    (error ()
      (set-status ui "Storage error · change not confirmed")
      nil)))

(defun set-transition (ui value)
  (setf (workspace-ui-transition ui) value)
  (dolist (widget (list (workspace-ui-composer ui) (workspace-ui-new-project ui)
                        (workspace-ui-new-session ui) (workspace-ui-project-button ui)
                        (workspace-ui-session-button ui) (workspace-ui-rename-entry ui)
                        (workspace-ui-rename-project ui) (workspace-ui-rename-session ui)))
    (setf (gtk:widget-sensitive-p widget) (not value))))

(defun change-workspace (ui command args)
  (when (and (workspace-ui-ready-p ui) (not (workspace-ui-transition ui)))
    (set-transition ui (cons command args))
    (unless (if (workspace-ui-current-session ui)
                (save-current-draft ui :before-switch)
                (submit ui command args command))
      (set-transition ui nil))))

(defun request-snapshot (ui)
  (submit ui :snapshot nil :snapshot))

(defun store-result (ui result)
  (let ((id (syntrava/workspace-worker:result-id result))
        (status (syntrava/workspace-worker:result-status result)))
    (cond
      ((zerop id)
       (case status
         (:ready
          (setf (workspace-ui-ready-p ui) t)
          (set-status ui "Local storage ready · loading workspace")
          (request-snapshot ui))
         (otherwise
          (setf (workspace-ui-failed-p ui) t)
          (set-status ui "Local storage unavailable · no changes will be saved"))))
      (t
       (let ((action (gethash id (workspace-ui-pending ui))))
         (remhash id (workspace-ui-pending ui))
         (unless (eq status :ok)
           (when (workspace-ui-transition ui) (set-transition ui nil)))
         (case status
           (:ok
            (case action
              (:snapshot
               (let ((snapshot (first (syntrava/workspace-worker:result-values result))))
                 (unwind-protect
                      (progn (setf (workspace-ui-rendering-p ui) t)
                             (render-snapshot ui snapshot))
                   (setf (workspace-ui-rendering-p ui) nil)
                   (set-transition ui nil))))
              (:create-project
               (let ((project (first (syntrava/workspace-worker:result-values result))))
                 (set-status ui "Project created · creating its first conversation")
                 (submit ui :create-session (list project "New conversation") :create-session)))
              (:create-session
               (set-status ui "Conversation created · loading")
               (request-snapshot ui))
              ((:rename-project :rename-session)
               (request-snapshot ui))
              (:select-project
               (set-status ui "Project selected · loading")
               (request-snapshot ui))
              (:select-session
               (set-status ui "Conversation selected · loading")
               (request-snapshot ui))
              (:before-switch
               (let ((change (workspace-ui-transition ui)))
                 (unless (and change (submit ui (car change) (cdr change) (car change)))
                   (set-transition ui nil))))
              (:save-draft
               (set-status ui "Saved locally"))
              (:smoke-save
               (setf *smoke-stage* :awaiting-read-back)
               (submit ui :load-draft
                       (list (workspace-ui-current-project ui)
                             (workspace-ui-current-session ui))
                       :smoke-load))
              (:smoke-load
               (if (string= *smoke-draft*
                            (first (syntrava/workspace-worker:result-values result)))
                   (progn
                     (setf *smoke-stage* :complete *smoke-passed* t)
                     (format t "SYNTRAVA_PERSISTENT_WORKSPACE PASS~%")
                     (finish-output)
                     (gio:application-quit *application*))
                   (progn
                     (setf *smoke-stage* :failed *smoke-failed* t)
                     (format *error-output* "Persisted draft read-back mismatch.~%")
                     (gio:application-quit *application*))))
              (:load-draft
               (set-status ui "Draft loaded"))))
           (:rejected (set-status ui "Change rejected · workspace identity mismatch"))
           (:unconfirmed (set-status ui "Save outcome uncertain · inspect workspace before retrying"))
           (otherwise (set-status ui "Storage unavailable · change not confirmed"))))))))

(defun render-snapshot (ui snapshot)
  (let* ((projects (getf snapshot :projects))
         (project (getf snapshot :project))
         (session (getf snapshot :session))
         (sessions (getf snapshot :sessions))
         (draft (getf snapshot :draft)))
    (setf (workspace-ui-projects ui) projects
          (workspace-ui-sessions ui) sessions
          (workspace-ui-current-project ui) project
          (workspace-ui-current-session ui) session)
    (cond
      ((null projects)
       (set-status ui "Creating your local workspace")
       (submit ui :create-project (list "My workspace") :create-project))
      ((and project (null session))
       (setf (workspace-ui-current-project ui) project)
       (setf (gtk:button-label (workspace-ui-project-button ui))
             (second (find project projects :key #'first)))
       (setf (gtk:label-text (workspace-ui-subtitle ui))
             (format nil "~A · No conversations"
                     (second (find project projects :key #'first))))
       (setf (gtk:label-text (workspace-ui-title ui)) "Start a conversation")
       (setf (gtk:text-buffer-text
              (gtk:text-view-buffer (workspace-ui-reader ui))) "")
       (setf (gtk:text-buffer-text
              (gtk:text-view-buffer (workspace-ui-composer ui))) "")
       (set-status ui "Local workspace ready · create a conversation"))
      (t
       (setf (workspace-ui-current-project ui) project
             (workspace-ui-current-session ui) session)
       (let ((project-name (second (find project projects :key #'first)))
             (session-name (second (find session sessions :key #'first))))
         (setf (gtk:button-label (workspace-ui-project-button ui)) (format nil "~A  ↻" project-name)
               (gtk:button-label (workspace-ui-session-button ui)) (format nil "~A  ↻" session-name)
               (gtk:label-text (workspace-ui-subtitle ui)) project-name
               (gtk:label-text (workspace-ui-title ui)) session-name
               (gtk:text-buffer-text (gtk:text-view-buffer (workspace-ui-reader ui)))
               "Your conversation history will appear here.")
         ;; Drafts are loaded only after the exact owner IDs are restored.
         (unless (string= (gtk:text-buffer-text
                           (gtk:text-view-buffer (workspace-ui-composer ui)))
                          (or draft ""))
           (setf (gtk:text-buffer-text
                  (gtk:text-view-buffer (workspace-ui-composer ui))) (or draft "")))
         (set-status ui "Workspace loaded · draft restored"))))))

(defun save-current-draft (ui &optional (action :save-draft))
  (when (and (workspace-ui-ready-p ui)
             (workspace-ui-current-project ui)
             (workspace-ui-current-session ui))
    (submit ui :save-draft
            (list (workspace-ui-current-project ui)
                  (workspace-ui-current-session ui)
                  (gtk:text-buffer-text
                   (gtk:text-view-buffer (workspace-ui-composer ui))))
            action)))

(defun next-id (rows current)
  (let ((tail (member current rows :key #'first)))
    (first (or (second tail) (first rows)))))

(defun cycle-project (ui)
  (let ((id (next-id (workspace-ui-projects ui) (workspace-ui-current-project ui))))
    (when (and id (not (eql id (workspace-ui-current-project ui))))
      (change-workspace ui :select-project (list id)))))

(defun cycle-session (ui)
  (let ((id (next-id (workspace-ui-sessions ui) (workspace-ui-current-session ui))))
    (when (and id (not (eql id (workspace-ui-current-session ui))))
      (change-workspace ui :select-session (list (workspace-ui-current-project ui) id)))))

(defun build-workspace (window writer)
  (let* ((root (vertical 0))
         (header (adw:make-header-bar))
         (rail-toggle (gtk:make-button :label "Hide conversations"))
         (split (gtk:make-paned :orientation gtk:+orientation-horizontal+))
         (rail (vertical 10))
         (body (vertical 12))
         (project-button (gtk:make-button :label "Loading workspace…"))
         (session-button (gtk:make-button :label "Loading conversation…"))
         (new-project (gtk:make-button :label "+ New project"))
         (new-session (gtk:make-button :label "+ New conversation"))
         (rename-entry (gtk:make-entry))
         (rename-project (gtk:make-button :label "Rename project"))
         (rename-session (gtk:make-button :label "Rename conversation"))
         (title (label "Welcome to Syntrava" "title-1"))
         (subtitle (label "Local workspace" "dim-label"))
         (reader (gtk:make-text-view))
         (composer (gtk:make-text-view))
         (status (label "Starting private local storage…" "dim-label"))
         (send (gtk:make-button :label "Send"))
         (ui (make-workspace-ui :writer writer :rail-toggle rail-toggle
                                :rail rail :body body :title title :subtitle subtitle
                                :reader reader :composer composer :status status
                                :project-button project-button :session-button session-button
                                :new-project new-project :new-session new-session :send send
                                :rename-entry rename-entry :rename-project rename-project
                                :rename-session rename-session)))
    (setf (adw:header-bar-title-widget header)
          (adw:make-window-title :title "Syntrava" :subtitle "Local workspace")
          (adw:window-content window) root
          (gtk:widget-vexpand-p split) t
          (gtk:widget-hexpand-p split) t
          (gtk:widget-margin-all rail) 16
          (gtk:widget-margin-all body) 24
          (gtk:paned-start-child split) rail
          (gtk:paned-end-child split) body
          (gtk:paned-position split) 248
          (gtk:paned-resize-start-child-p split) t
          (gtk:paned-shrink-start-child-p split) t
          (gtk:paned-shrink-end-child-p split) t
          (gtk:text-view-editable-p reader) nil
          (gtk:text-view-cursor-visible-p reader) nil
          (gtk:text-view-wrap-mode reader) gtk:+wrap-mode-word-char+
          (gtk:text-view-wrap-mode composer) gtk:+wrap-mode-word-char+
          (gtk:widget-sensitive-p send) nil)
    (append-widgets root header split)
    (adw:header-bar-pack-start header rail-toggle)
    (gtk:widget-add-css-class rail-toggle "flat")
    (gtk:widget-add-css-class rail "sidebar")
    (gtk:widget-add-css-class send "suggested-action")
    (gtk:widget-add-css-class new-project "flat")
    (gtk:widget-add-css-class new-session "flat")
    (gtk:widget-hexpand-p project-button) t
    (gtk:widget-hexpand-p session-button) t
    (gtk:widget-hexpand-p status) t
    (dolist (entry (list (cons reader '(16 16 16 16))
                         (cons composer '(10 10 12 12))))
      (destructuring-bind (top bottom left right) (cdr entry)
        (gir:invoke ((car entry) 'set-top-margin) top)
        (gir:invoke ((car entry) 'set-bottom-margin) bottom)
        (gir:invoke ((car entry) 'set-left-margin) left)
        (gir:invoke ((car entry) 'set-right-margin) right)))
    (let ((reader-scroll (scroll reader))
          (composer-scroll (scroll composer))
          (footer (horizontal)))
      (gir:invoke (composer-scroll 'set-min-content-height) 90)
      (setf (gtk:widget-vexpand-p composer-scroll) nil)
      (append-widgets footer status send)
      (append-widgets rail (label "PROJECTS" "caption") project-button new-project
                      (label "CONVERSATIONS" "caption") session-button new-session)
      (append-widgets rail (label "RENAME" "caption") rename-entry rename-project rename-session)
      (append-widgets body title subtitle reader-scroll
                      (label "MESSAGE" "heading") composer-scroll footer))
    (labels ((toggle-rail ()
               (let ((show (not (gtk:widget-visible-p rail))))
                 (setf (gtk:widget-visible-p rail) show
                       (gtk:button-label rail-toggle)
                       (if show "Hide conversations" "Show conversations"))
                 show)))
      (gtk:connect rail-toggle "clicked"
                   (lambda (widget) (declare (ignore widget)) (toggle-rail)))
      (gtk:connect new-project "clicked"
                   (lambda (widget)
                     (declare (ignore widget))
                     (change-workspace ui :create-project (list "New project"))))
      (gtk:connect new-session "clicked"
                   (lambda (widget)
                     (declare (ignore widget))
                     (if (workspace-ui-current-project ui)
                         (change-workspace ui :create-session
                                           (list (workspace-ui-current-project ui) "New conversation"))
                         (set-status ui "Create a project first"))))
      (gtk:connect rename-project "clicked"
                   (lambda (widget)
                     (declare (ignore widget))
                     (when (workspace-ui-current-project ui)
                       (change-workspace ui :rename-project
                                         (list (workspace-ui-current-project ui)
                                               (gir:invoke (rename-entry 'get-text)))))))
      (gtk:connect rename-session "clicked"
                   (lambda (widget)
                     (declare (ignore widget))
                     (when (workspace-ui-current-session ui)
                       (change-workspace ui :rename-session
                                         (list (workspace-ui-current-project ui)
                                               (workspace-ui-current-session ui)
                                               (gir:invoke (rename-entry 'get-text)))))))
      (gtk:connect project-button "clicked"
                   (lambda (widget) (declare (ignore widget)) (cycle-project ui)))
      (gtk:connect session-button "clicked"
                   (lambda (widget) (declare (ignore widget)) (cycle-session ui)))
      (gtk:connect (gtk:text-view-buffer composer) "changed"
                   (lambda (buffer)
                     (declare (ignore buffer))
                     (when (and (workspace-ui-ready-p ui)
                                (not (workspace-ui-rendering-p ui))
                                (workspace-ui-current-session ui))
                       (incf (workspace-ui-draft-generation ui))
                       (let ((generation (workspace-ui-draft-generation ui))
                             (project (workspace-ui-current-project ui))
                             (session (workspace-ui-current-session ui)))
                         (set-status ui "Unsaved draft")
                         (gtk:timeout-add
                          450
                          (lambda ()
                            (when (and (not (workspace-ui-transition ui))
                                       (= generation (workspace-ui-draft-generation ui))
                                       (eql session (workspace-ui-current-session ui))
                                       (eql project (workspace-ui-current-project ui)))
                              (save-current-draft ui))
                            nil))))))
    (values ui root))))

(defun run-workspace ()
  (let* ((args (uiop:command-line-arguments))
         (smoke (member "--smoke" args :test #'string=))
         (narrow (member "--narrow" args :test #'string=))
         (scratch (when smoke
                    (uiop:ensure-directory-pathname
                     (string (sb-posix:mkdtemp
                              (namestring (merge-pathnames "syntrava-smoke-XXXXXX"
                                                          (uiop:temporary-directory))))))))
         (writer (syntrava/workspace-worker:start-writer :state-home scratch))
         (ui nil)
         (failed nil)
         (app (progn
                (adw:init)
                (gtk:make-application
                 :application-id (if smoke "io.github.sguzman.Syntrava.Smoke"
                                     "io.github.sguzman.Syntrava")
                 :flags gio:+application-flags-flags-none+))))
    (setf *smoke* smoke *smoke-passed* nil *smoke-failed* nil
          *smoke-stage* :waiting-workspace *application* app)
    (gtk:connect
     app "activate"
     (lambda (application)
       (handler-case
           (let ((window (adw:make-application-window :app application)))
             (setf (gtk:window-title window) "Syntrava")
             (gir:invoke (window 'set-default-size) (if narrow 930 1220) 740)
             (setf ui (first (multiple-value-list (build-workspace window writer))))
             (setf *ui* ui)
             (gtk:window-present window)
             (unless smoke (gir:invoke ((workspace-ui-composer ui) 'grab-focus))))
         (error (condition)
           (setf failed t)
           (format *error-output* "Native activation: ~A~%" condition)
           (gio:application-quit application)))))
    (let ((timer
            (gtk:timeout-add
             40
             (lambda ()
               (when ui
                 (dolist (result (syntrava/workspace-worker:poll-results writer))
                   (handler-case (store-result ui result)
                     (error (condition)
                       (setf failed t)
                       (set-status ui (format nil "Workspace error: ~A" condition))))))
               (when (and smoke ui (workspace-ui-ready-p ui)
                          (eq *smoke-stage* :waiting-workspace)
                          (not failed))
                 (handler-case
                     (if (workspace-ui-current-session ui)
                         (progn
                           (setf (gtk:text-buffer-text
                                  (gtk:text-view-buffer (workspace-ui-composer ui)))
                                 *smoke-draft*)
                           (save-current-draft ui :smoke-save)
                           (setf *smoke-stage* :awaiting-save))
                         (set-status ui "Waiting for initial workspace…"))
                   (error (condition)
                     (setf failed t *smoke-failed* t)
                     (format *error-output* "Persistent workspace smoke: ~A~%" condition)
                     (gio:application-quit app))))
               (if (or failed *smoke-passed*) nil t)))))
      (declare (ignore timer))
      (unwind-protect
           (let ((status (gtk:application-run app nil)))
             ;; GTK is no longer dispatching timers. Capture the final composer
             ;; buffer before stopping the FIFO writer, including edits made
             ;; less than the debounce interval before the window closed.
             ;; This is a best-effort queue acceptance, not a durable ack.
             (when (and ui (not smoke) (workspace-ui-ready-p ui)
                        (workspace-ui-current-session ui))
               (unless (save-current-draft ui :close-flush)
                 (setf failed t)
                 (format *error-output*
                         "Final draft could not be queued; save unconfirmed.~%")))
             (if (or failed (and smoke (not *smoke-passed*))) 1 status))
        (syntrava/workspace-worker:join-writer writer)
        (when scratch
          (uiop:delete-directory-tree scratch :validate t :if-does-not-exist :ignore))))))

(defun main ()
  (uiop:quit
   (sb-int:with-float-traps-masked (:divide-by-zero :invalid :overflow
                                    :underflow :inexact)
     (run-workspace))))
