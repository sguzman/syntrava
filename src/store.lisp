;;;; S1 workspace metadata only. No transcript history, transport or GTK.
(defpackage #:syntrava/store
  (:use #:cl)
  (:export #:open-store #:close-store #:with-store
           #:create-project #:create-session #:rename-project #:rename-session
           #:list-projects #:list-sessions #:select-project #:select-session
           #:selection #:save-draft #:load-draft #:workspace-error))
(in-package #:syntrava/store)

(define-condition workspace-error (error)
  ((reason :initarg :reason :reader reason))
  (:report (lambda (condition stream)
             (format stream "Workspace store: ~A" (reason condition)))))

(defun fail (reason)
  (error 'workspace-error :reason reason))

(defun require-text (value &key name)
  (unless (and (stringp value)
               (not (find #\Null value))
               (or (not name)
                   (and (<= 1 (length value) 200)
                        (find-if-not (lambda (ch)
                                       (member ch '(#\Space #\Tab #\Newline #\Return)))
                                     value))))
    (fail "Invalid text or name"))
  value)

(defun require-id (id)
  (unless (and (integerp id) (<= 1 id 9223372036854775807))
    (fail "Invalid workspace identity"))
  id)

(defun open-store (path)
  "Open a dedicated local database. Caller owns the private directory and
single writer lifetime. Unknown schemas fail without attempting migration."
  (let* ((existing (probe-file path))
         (db (sqlite:connect path :busy-timeout 2000))
         (success nil))
    (unwind-protect
         (progn
           (sqlite:execute-non-query db "PRAGMA foreign_keys = ON")
           (unless (= 1 (sqlite:execute-single db "PRAGMA foreign_keys"))
             (fail "Foreign keys unavailable"))
           (sqlite:execute-non-query db "PRAGMA synchronous = FULL")
           (let ((version (sqlite:execute-single db "PRAGMA user_version")))
             (cond
               ((and (not existing) (= version 0))
                (sqlite:with-transaction db
                  (sqlite:execute-non-query db
                    "CREATE TABLE project (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL)")
                  (sqlite:execute-non-query db
                    "CREATE TABLE session (id INTEGER PRIMARY KEY AUTOINCREMENT, project_id INTEGER NOT NULL REFERENCES project(id), title TEXT NOT NULL, draft TEXT NOT NULL DEFAULT '', UNIQUE(project_id,id))")
                  (sqlite:execute-non-query db
                    "CREATE TABLE selection (singleton INTEGER PRIMARY KEY CHECK(singleton=1), project_id INTEGER REFERENCES project(id), session_id INTEGER, CHECK(session_id IS NULL OR project_id IS NOT NULL), FOREIGN KEY(project_id,session_id) REFERENCES session(project_id,id))")
                  (sqlite:execute-non-query db "INSERT INTO selection(singleton) VALUES(1)")
                  (sqlite:execute-non-query db "PRAGMA user_version=1")))
               ((/= version 1) (fail "Unsupported or uninitialized schema version"))))
           ;; Check the expected tables and singleton rather than silently
           ;; replacing an incomplete database.
           (sqlite:execute-to-list db "SELECT id,name FROM project LIMIT 0")
           (sqlite:execute-to-list db "SELECT id,project_id,title,draft FROM session LIMIT 0")
           (unless (= 1 (sqlite:execute-single db
                         "SELECT count(*) FROM selection WHERE singleton=1"))
             (fail "Missing selection record"))
           (when (sqlite:execute-to-list db "PRAGMA foreign_key_check")
             (fail "Invalid workspace references"))
           (setf success t)
           db)
      (unless success (sqlite:disconnect db)))))

(defun close-store (db) (sqlite:disconnect db))

(defmacro with-store ((db path) &body body)
  `(let ((,db (open-store ,path)))
     (unwind-protect (progn ,@body)
       (close-store ,db))))

(defun require-project (db id)
  (unless (sqlite:execute-single db "SELECT id FROM project WHERE id=?" (require-id id))
    (fail "Unknown project"))
  id)

(defun require-session (db project id)
  (require-project db project)
  (unless (sqlite:execute-single db
            "SELECT id FROM session WHERE project_id=? AND id=?" project (require-id id))
    (fail "Unknown session in project"))
  id)

(defun create-project (db name)
  (sqlite:execute-non-query db "INSERT INTO project(name) VALUES(?)"
                            (require-text name :name t))
  (sqlite:last-insert-rowid db))

(defun create-session (db project title)
  (sqlite:execute-non-query db "INSERT INTO session(project_id,title) VALUES(?,?)"
                            (require-project db project) (require-text title :name t))
  (sqlite:last-insert-rowid db))

(defun rename-project (db project name)
  (sqlite:execute-non-query db "UPDATE project SET name=? WHERE id=?"
                            (require-text name :name t) (require-project db project))
  project)

(defun rename-session (db project session title)
  (sqlite:execute-non-query db "UPDATE session SET title=? WHERE project_id=? AND id=?"
                            (require-text title :name t) project (require-session db project session))
  session)

(defun list-projects (db)
  (sqlite:execute-to-list db "SELECT id,name FROM project ORDER BY id"))

(defun list-sessions (db project)
  (sqlite:execute-to-list db "SELECT id,title FROM session WHERE project_id=? ORDER BY id"
                          (require-project db project)))

(defun selection (db)
  "Return project and session IDs (NIL if no selection) as two values."
  (destructuring-bind (project session)
      (first (sqlite:execute-to-list db
               "SELECT project_id,session_id FROM selection WHERE singleton=1"))
    (values project session)))

(defun select-project (db project)
  (sqlite:with-transaction db
    (let ((session (sqlite:execute-single db
                     "SELECT id FROM session WHERE project_id=? ORDER BY id LIMIT 1"
                     (require-project db project))))
      (sqlite:execute-non-query db
        "UPDATE selection SET project_id=?,session_id=? WHERE singleton=1" project session)
      (values project session))))

(defun select-session (db project session)
  (sqlite:execute-non-query db
    "UPDATE selection SET project_id=?,session_id=? WHERE singleton=1"
    project (require-session db project session))
  (values project session))

(defun save-draft (db project session text)
  (sqlite:execute-non-query db
    "UPDATE session SET draft=? WHERE project_id=? AND id=?"
    (require-text text) project (require-session db project session))
  t)

(defun load-draft (db project session)
  (sqlite:execute-single db "SELECT draft FROM session WHERE project_id=? AND id=?"
                         project (require-session db project session)))
