(defpackage #:syntrava/worker-tests
  (:use #:cl #:fiveam #:syntrava/workspace-worker)
  (:export #:run-tests))
(in-package #:syntrava/worker-tests)
(def-suite worker-suite)
(in-suite worker-suite)

(defmacro with-private-home ((home) &body body)
  `(uiop:with-temporary-file (:pathname tmp :stream stream)
     (close stream)
     (let ((,home (uiop:ensure-directory-pathname
                    (make-pathname :type nil :defaults tmp))))
       (unwind-protect
            (progn (sb-posix:mkdir (string-right-trim "/" (namestring ,home)) #o700)
                   ,@body)
         (when (uiop:directory-exists-p ,home)
           (uiop:delete-directory-tree ,home :validate t :if-does-not-exist :ignore))))))

(defun await-results (writer count)
  (loop with results = nil
        repeat 500
        do (setf results (nconc results (poll-results writer)))
        when (>= (length results) count) return results
        do (sleep 0.01)
        finally (error "Timed out waiting for local writer")))

(defun command (writer operation &rest args)
  (let* ((id (apply #'submit-command writer operation args))
         (r (first (await-results writer 1))))
    (is (= id (result-id r)))
    (is (eq :ok (result-status r)))
    (values-list (result-values r))))

(test fifo-restart-and-privacy
  (with-private-home (home)
    (let (project session)
      (let ((writer (start-writer :state-home home)))
        (unwind-protect
             (progn
               (is (eq :ready (result-status (first (await-results writer 1)))))
               (setf project (command writer :create-project "Workspace")
                     session (command writer :create-session project "Chat"))
               (let ((second-session (command writer :create-session project "Another chat")))
                 (is (/= session second-session))
                 (is (= second-session
                        (getf (command writer :snapshot) :session)))
                 ;; Keep the first conversation as the selected restart target.
                 (command writer :select-session project session))
               (let* ((text (copy-seq "café · λ "))
                      (id (submit-command writer :save-draft project session text))
                      (next (submit-command writer :select-session project session)))
                 (setf (char text 0) #\X)
                 (let ((results (await-results writer 2)))
                   (is (equal (list id next) (mapcar #'result-id results)))
                   (is (every (lambda (r) (eq :ok (result-status r))) results))))
          (join-writer writer)))
      (let* ((path (private-workspace-path home))
             (mode (sb-posix:stat-mode (sb-posix:stat (namestring path)))))
        (is (= #o600 (logand mode #o777))))
      (let ((writer (start-writer :state-home home)))
        (unwind-protect
             (progn
               (is (eq :ready (result-status (first (await-results writer 1)))))
               (let ((s (command writer :snapshot)))
                 (is (= project (getf s :project)))
                 (is (= session (getf s :session)))
                 (is (string= "café · λ " (getf s :draft))))
               (submit-command writer :save-draft (+ project 99) session "foreign")
               (is (eq :rejected (result-status (first (await-results writer 1)))))
               (is (string= "café · λ " (command writer :load-draft project session))))
          (join-writer writer)))))))

(test bounded-and-drained
  (with-private-home (home)
    (let ((writer (start-writer :state-home home :limit 1)))
      (unwind-protect
           (progn
             (is (eq :ready (result-status (first (await-results writer 1)))))
             (let ((id (submit-command writer :create-project "Queued")))
               (signals writer-unavailable (submit-command writer :snapshot))
               (request-stop writer)
               (signals writer-unavailable (submit-command writer :snapshot))
               (let ((r (first (await-results writer 1))))
                 (is (= id (result-id r)))
                 (is (eq :ok (result-status r))))))
        (join-writer writer)))))

(test rejects-insecure-directory
  (with-private-home (home)
    (let ((dir (merge-pathnames "syntrava/" home)))
      (sb-posix:mkdir (string-right-trim "/" (namestring dir)) #o755)
      (sb-posix:chmod (string-right-trim "/" (namestring dir)) #o755)
      (let ((writer (start-writer :state-home home)))
        (unwind-protect
             (is (eq :unavailable (result-status (first (await-results writer 1)))))
          (join-writer writer)))
      (is (not (probe-file (merge-pathnames "workspace.sqlite" dir)))))))

(defun run-tests ()
  (unless (run! 'worker-suite) (error "Workspace writer tests failed"))
  (format t "SYNTRAVA_WRITER_TESTS PASS~%"))
