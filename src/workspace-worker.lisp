;;;; S1 local writer boundary. No GTK, provider or transport dependency.
(eval-when (:compile-toplevel :load-toplevel :execute)
  (require :sb-posix))
(defpackage #:syntrava/workspace-worker
  (:use #:cl)
  (:export #:private-workspace-path #:start-writer #:submit-command
           #:poll-results #:request-stop #:join-writer
           #:result-id #:result-status #:result-values
           #:writer-unavailable))
(in-package #:syntrava/workspace-worker)

(define-condition writer-unavailable (error) ()
  (:report (lambda (c s) (declare (ignore c))
             (write-string "Workspace writer unavailable or busy" s))))

(defun lstat-if-present (path)
  (handler-case (sb-posix:lstat path)
    (sb-posix:syscall-error (c)
      (if (= (sb-posix:syscall-errno c) sb-posix:enoent) nil (error c)))))

(defun private-workspace-path (&optional state-home)
  "Create/check a private application directory; never chmod an existing directory.
Reject symlink, wrong owner and group/other access at the application boundary."
  (let* ((xdg (or state-home (uiop:getenv "XDG_STATE_HOME")))
         (base (if (and xdg (plusp (length (namestring xdg)))
                        (uiop:absolute-pathname-p (pathname xdg)))
                   (uiop:ensure-directory-pathname xdg)
                   (merge-pathnames ".local/state/" (user-homedir-pathname))))
         (dir (merge-pathnames "syntrava/" base))
         (name (string-right-trim "/" (namestring dir)))
         (file (merge-pathnames "workspace.sqlite" dir)))
    (ensure-directories-exist (merge-pathnames ".syntrava-parent" base))
    (unless (lstat-if-present name)
      (handler-case (sb-posix:mkdir name #o700)
        (sb-posix:syscall-error (c)
          (unless (= (sb-posix:syscall-errno c) sb-posix:eexist) (error c)))))
    (let ((info (sb-posix:lstat name)))
      (unless (and (= (logand (sb-posix:stat-mode info) #o170000) #o040000)
                   (= (sb-posix:stat-uid info) (sb-posix:getuid))
                   (zerop (logand (sb-posix:stat-mode info) #o077)))
        (error "Workspace directory must be owned by this user, private and not a symlink.")))
    (let ((info (lstat-if-present (namestring file))))
      (when (and info
                 (not (and (= (logand (sb-posix:stat-mode info) #o170000) #o100000)
                           (= (sb-posix:stat-uid info) (sb-posix:getuid))
                           (= (sb-posix:stat-nlink info) 1)
                           (zerop (logand (sb-posix:stat-mode info) #o077)))))
        (error "Existing workspace database must be a private regular file.")))
    file))

(defstruct result id status values)
(defstruct (writer (:constructor %make-writer))
  (lock (sb-thread:make-mutex :name "workspace writer"))
  (wake (sb-thread:make-waitqueue))
  (queue nil)
  (results nil)
  (next-id 0)
  (outstanding 0)
  (accepting t)
  (limit 64)
  thread)

(defparameter *commands*
  '((:snapshot . 0) (:create-project . 1) (:create-session . 2)
    (:rename-project . 2) (:rename-session . 3)
    (:select-project . 1) (:select-session . 2)
    (:save-draft . 3) (:load-draft . 2)))

(defun snapshot (db)
  (multiple-value-bind (project session) (syntrava/store:selection db)
    (list :projects (syntrava/store:list-projects db)
          :project project :session session
          :sessions (when project (syntrava/store:list-sessions db project))
          :draft (if session (syntrava/store:load-draft db project session) ""))))

(defun execute-command (db command args)
  (ecase command
    (:snapshot (snapshot db))
    (:create-project (apply #'syntrava/store:create-project db args))
    (:create-session
     (let ((session (apply #'syntrava/store:create-session db args)))
       (syntrava/store:select-session db (first args) session)
       session))
    (:rename-project (apply #'syntrava/store:rename-project db args))
    (:rename-session (apply #'syntrava/store:rename-session db args))
    (:select-project (apply #'syntrava/store:select-project db args))
    (:select-session (apply #'syntrava/store:select-session db args))
    (:save-draft (apply #'syntrava/store:save-draft db args))
    (:load-draft (apply #'syntrava/store:load-draft db args))))

(defun publish (writer result)
  (sb-thread:with-mutex ((writer-lock writer))
    (push result (writer-results writer))))

(defun next-command (writer)
  (sb-thread:with-mutex ((writer-lock writer))
    (loop while (and (null (writer-queue writer)) (writer-accepting writer))
          do (sb-thread:condition-wait (writer-wake writer) (writer-lock writer)))
    (pop (writer-queue writer))))

(defun fail-pending (writer)
  (sb-thread:with-mutex ((writer-lock writer))
    (setf (writer-accepting writer) nil)
    (dolist (request (writer-queue writer))
      (push (make-result :id (first request) :status :unavailable)
            (writer-results writer)))
    (setf (writer-queue writer) nil)))

(defun worker-loop (writer path)
  (handler-case
      (let ((db (syntrava/store:open-store path)))
        (unwind-protect
             (progn
               ;; The parent directory is already private. Tighten the newly
               ;; created database before publishing the ready acknowledgment.
               (sb-posix:chmod (namestring path) #o600)
               (publish writer (make-result :id 0 :status :ready))
               (loop for request = (next-command writer) while request do
                 (destructuring-bind (id command args) request
                   (publish writer
                     (handler-case
                         (make-result :id id :status :ok
                                      :values (multiple-value-list
                                               (execute-command db command args)))
                       (syntrava/store:workspace-error ()
                         (make-result :id id :status :rejected))
                       (error ()
                         ;; No private SQL or draft in diagnostics. A native
                         ;; failure is unconfirmed, not proof of rollback.
                         (make-result :id id :status :unconfirmed)))))))
          (syntrava/store:close-store db)))
    (error ()
      (publish writer (make-result :id 0 :status :unavailable))
      (fail-pending writer))))

(defun start-writer (&key state-home (limit 64))
  "Returns immediately. Only worker thread opens and owns SQLite.
Result 0 reports asynchronous startup readiness/failure."
  (check-type limit (integer 1 1024))
  (let ((writer (%make-writer :limit limit)))
    (setf (writer-thread writer)
          (sb-thread:make-thread
           (lambda ()
             (handler-case
                 (worker-loop writer (private-workspace-path state-home))
               (error ()
                 (publish writer (make-result :id 0 :status :unavailable))
                 (fail-pending writer))))
           :name "Syntrava workspace writer"))
    writer))

(defun submit-command (writer command &rest args)
  "Submit only bounded, typed local commands; copy mutable text.
Never blocks on database I/O. Returns a correlation ID."
  (let ((spec (assoc command *commands*)))
    (unless (and spec (= (length args) (cdr spec))
                 (every (lambda (x) (or (integerp x) (stringp x))) args))
      (error "Invalid workspace command")))
  (sb-thread:with-mutex ((writer-lock writer))
    (unless (and (writer-accepting writer)
                 (< (writer-outstanding writer) (writer-limit writer)))
      (error 'writer-unavailable))
    (let ((id (incf (writer-next-id writer))))
      (incf (writer-outstanding writer))
      (setf (writer-queue writer)
            (nconc (writer-queue writer)
                   (list (list id command (mapcar (lambda (x)
                                                   (if (stringp x) (copy-seq x) x))
                                                 args)))))
      (sb-thread:condition-notify (writer-wake writer))
      id)))

(defun poll-results (writer)
  "Drain acknowledgments in publication order. Safe to call on GTK thread."
  (sb-thread:with-mutex ((writer-lock writer))
    (let ((results (nreverse (writer-results writer))))
      (setf (writer-results writer) nil)
      (decf (writer-outstanding writer)
            (count-if (lambda (r) (plusp (result-id r))) results))
      results)))

(defun request-stop (writer)
  "Stop accepting work; drain already accepted commands."
  (sb-thread:with-mutex ((writer-lock writer))
    (setf (writer-accepting writer) nil)
    (sb-thread:condition-notify (writer-wake writer)))
  writer)

(defun join-writer (writer)
  "Blocking shutdown, only after leaving GTK's event loop."
  (request-stop writer)
  (sb-thread:join-thread (writer-thread writer)))
