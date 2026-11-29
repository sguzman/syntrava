;;;; S1.2: native workspace preview, with disposable local fixtures.
(defpackage #:syntrava/desktop
  (:use #:cl)
  (:export #:main #:run-workspace))
(in-package #:syntrava/desktop)

(defparameter *fixture-sessions*
  '(("Architecture" "Define the boundaries before implementing the workspace."
     "A local-first application keeps history on this machine. The persistence writer will own durable mutations; the interface will consume read models.")
    ("Implementation" "Build the first native vertical slice."
     "Start with the project rail, transcript and composer. Provider integration is deliberately outside this slice.")
    ("Testing" "Verify the interface with disposable fixtures."
     "Check normal and narrow window layouts, selectable Unicode text, keyboard navigation and clean shutdown. No credentials or provider calls are involved.")))

(defun vertical (&optional (spacing 8))
  (gtk:make-box :orientation gtk:+orientation-vertical+ :spacing spacing))

(defun horizontal (&optional (spacing 8))
  (gtk:make-box :orientation gtk:+orientation-horizontal+ :spacing spacing))

(defun label (text &optional class)
  (let ((widget (gtk:make-label :str text)))
    (setf (gtk:label-xalign widget) 0.0
          (gtk:label-wrap-p widget) t
          (gtk:label-selectable-p widget) nil)
    (when class (gtk:widget-add-css-class widget class))
    widget))

(defun append-widgets (box &rest widgets)
  (dolist (widget widgets box)
    (gtk:box-append box widget)))

(defun scroll (child)
  (let ((widget (gtk:make-scrolled-window)))
    (setf (gtk:scrolled-window-child widget) child
          (gtk:widget-hexpand-p widget) t
          (gtk:widget-vexpand-p widget) t)
    widget))

(defun fixture-transcript (session)
  (format nil "YOU~%~%~A~%~%ASSISTANT · LOCAL FIXTURE~%~%~A"
          (second session) (third session)))

(defun build-workspace (window)
  "Build native widgets. Fixture selection is local and cannot dispatch."
  (let* ((root (vertical 0))
         (header (adw:make-header-bar))
         (rail-toggle (gtk:make-button :label "Hide conversations"))
         (split (gtk:make-paned :orientation gtk:+orientation-horizontal+))
         (rail (vertical 10))
         (body (vertical 12))
         (title (label "" "title-1"))
         (reader (gtk:make-text-view))
         (composer (gtk:make-text-view))
         (status (label "Local preview · no provider connected" "dim-label"))
         (send (gtk:make-button :label "Send"))
         (session-buttons nil)
         (drafts (make-hash-table :test #'equal))
         (current nil))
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
          (gtk:paned-resize-start-child-p split) nil
          (gtk:paned-shrink-start-child-p split) t
          (gtk:paned-shrink-end-child-p split) t
          (gtk:text-view-editable-p reader) nil
          (gtk:text-view-cursor-visible-p reader) nil
          (gtk:text-view-wrap-mode reader) gtk:+wrap-mode-word-char+
          (gtk:text-view-wrap-mode composer) gtk:+wrap-mode-word-char+
          (gtk:widget-sensitive-p send) nil)
    (adw:header-bar-pack-start header rail-toggle)
    (gtk:widget-add-css-class rail-toggle "flat")
    (gtk:widget-add-css-class rail "sidebar")
    (gtk:widget-add-css-class send "suggested-action")
    (gir:invoke (reader 'set-top-margin) 16)
    (gir:invoke (reader 'set-bottom-margin) 16)
    (gir:invoke (reader 'set-left-margin) 16)
    (gir:invoke (reader 'set-right-margin) 16)
    (gir:invoke (composer 'set-top-margin) 10)
    (gir:invoke (composer 'set-bottom-margin) 10)
    (gir:invoke (composer 'set-left-margin) 12)
    (gir:invoke (composer 'set-right-margin) 12)
    (let ((reader-scroll (scroll reader))
          (composer-scroll (scroll composer))
          (footer (horizontal)))
      (setf (gtk:widget-vexpand-p composer-scroll) nil
            (gtk:widget-hexpand-p status) t)
      (gir:invoke (composer-scroll 'set-min-content-height) 90)
      (append-widgets footer status send)
      (append-widgets body title
                      (label "Demo project / conversation" "dim-label")
                      reader-scroll
                      (label "Draft · kept in memory for this preview" "heading")
                      composer-scroll footer))
    (labels ((toggle-rail ()
               (let ((show (not (gtk:widget-visible-p rail))))
                 (setf (gtk:widget-visible-p rail) show
                       (gtk:button-label rail-toggle)
                       (if show "Hide conversations" "Show conversations"))
                 show))
             (select-session (session)
               (when current
                 (setf (gethash (first current) drafts)
                       (gtk:text-buffer-text (gtk:text-view-buffer composer))))
               (setf current session
                     (gtk:label-text title) (first session)
                     (gtk:text-buffer-text (gtk:text-view-buffer reader))
                     (fixture-transcript session)
                     (gtk:text-buffer-text (gtk:text-view-buffer composer))
                     (gethash (first session) drafts ""))
               (dolist (entry session-buttons)
                 (if (eq (car entry) session)
                     (progn
                       (gtk:widget-remove-css-class (cdr entry) "flat")
                       (gtk:widget-add-css-class (cdr entry) "suggested-action"))
                     (progn
                       (gtk:widget-remove-css-class (cdr entry) "suggested-action")
                       (gtk:widget-add-css-class (cdr entry) "flat"))))))
      (gtk:connect rail-toggle "clicked"
                   (lambda (widget)
                     (declare (ignore widget))
                     (toggle-rail)))
      (append-widgets rail (label "PROJECTS" "caption")
                      (label "Demo project" "title-3")
                      (label "CONVERSATIONS" "caption"))
      (dolist (session *fixture-sessions*)
        (let* ((selected session)
               (button (gtk:make-button :label (first selected))))
          (setf (gtk:widget-hexpand-p button) t)
          (gtk:connect button "clicked"
                       (lambda (widget)
                         (declare (ignore widget))
                         (select-session selected)))
          (push (cons selected button) session-buttons)
          (gtk:box-append rail button)))
      (gtk:box-append rail (label "Preview · sample data" "dim-label"))
      (select-session (first *fixture-sessions*))
      (append-widgets root header split)
      (values (list rail reader composer send)
              #'select-session
              composer
              title
              #'toggle-rail))))

(defun run-workspace ()
  "Run the native event loop. Return an exit status for packaging and CI."
  (let* ((args (uiop:command-line-arguments))
         (smoke (member "--smoke" args :test #'string=))
         (narrow (member "--narrow" args :test #'string=))
         (passed nil)
         (failed nil)
         (attempts 0)
         (app (progn
                (adw:init)
                (gtk:make-application
                 :application-id (if smoke "io.github.sguzman.Syntrava.Smoke"
                                     "io.github.sguzman.Syntrava")
                 :flags gio:+application-flags-flags-none+))))
    (gtk:connect
     app "activate"
     (lambda (application)
       (handler-case
           (let ((window (adw:make-application-window :app application)))
             (setf (gtk:window-title window) "Syntrava")
             (gir:invoke (window 'set-default-size) (if narrow 930 1220) 740)
             (multiple-value-bind (widgets select-session composer title toggle-rail)
                 (build-workspace window)
               (gtk:window-present window)
               (gir:invoke (composer 'grab-focus))
               (when smoke
                 (gtk:timeout-add
                  100
                  (lambda ()
                    (handler-case
                        (progn
                          (incf attempts)
                          (cond
                            ((and (gir:invoke (window 'get-mapped))
                                  (every (lambda (widget)
                                           (and (gir:invoke (widget 'get-mapped))
                                                (plusp (gir:invoke (widget 'get-width)))
                                                (plusp (gir:invoke (widget 'get-height)))))
                                         widgets))
                             (let ((buffer (gtk:text-view-buffer composer)))
                               (setf (gtk:text-buffer-text buffer) "Unicode: café · λ")
                               (funcall select-session (second *fixture-sessions*))
                               (assert (string= (gtk:label-text title) "Implementation"))
                               (assert (string= (gtk:text-buffer-text buffer) ""))
                               (funcall select-session (first *fixture-sessions*))
                               (assert (string= (gtk:text-buffer-text buffer)
                                                "Unicode: café · λ"))
                               (assert (not (funcall toggle-rail)))
                               (assert (not (gtk:widget-visible-p (first widgets))))
                               (assert (funcall toggle-rail))
                               (assert (gtk:widget-visible-p (first widgets)))
                               (assert (string= (gtk:text-buffer-text buffer)
                                                "Unicode: café · λ")))
                             (setf passed t)
                             (format t "SYNTRAVA_NATIVE_WINDOW PASS ~Dx~D~%"
                                     (gir:invoke (window 'get-width))
                                     (gir:invoke (window 'get-height)))
                             (format t "SYNTRAVA_WORKSPACE_FIXTURE PASS~%")
                             (finish-output)
                             (gtk:window-destroy window)
                             (gio:application-quit application)
                             nil)
                            ((>= attempts 50)
                             (error "Workspace widgets did not map."))
                            (t t)))
                      (error (condition)
                        (setf failed t)
                        (format *error-output* "Workspace smoke: ~A~%" condition)
                        (gio:application-quit application)
                        nil)))))))
         (error (condition)
           (setf failed t)
           (format *error-output* "Native activation: ~A~%" condition)
           (gio:application-quit application)))))
    (let ((status (gtk:application-run app nil)))
      (if (or failed (and smoke (not passed))) 1 status))))

(defun main ()
  ;; Only the native GUI lifecycle uses C-compatible floating-point traps.
  (uiop:quit
   (sb-int:with-float-traps-masked (:divide-by-zero :invalid :overflow
                                    :underflow :inexact)
     (run-workspace))))
