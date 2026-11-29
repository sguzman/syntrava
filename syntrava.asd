(asdf:defsystem "syntrava"
  :description "Native local-first AI workstation"
  :version "0.1.0"
  :license "MIT"
  :depends-on ("cl-gtk4" "cl-gtk4.adw" "syntrava/workspace-worker")
  :components ((:file "src/desktop"))
  :build-operation "program-op"
  :build-pathname "syntrava"
  :entry-point "syntrava/desktop:main")

(asdf:defsystem "syntrava/store"
  :description "Versioned local workspace metadata"
  :depends-on ("sqlite")
  :components ((:file "src/store"))
  :in-order-to ((test-op (test-op "syntrava/store-tests"))))

(asdf:defsystem "syntrava/store-tests"
  :depends-on ("syntrava/store" "fiveam")
  :components ((:file "tests/store"))
  :perform (test-op (op system)
             (declare (ignore op system))
             (uiop:symbol-call :syntrava/store-tests :run-tests)))

(asdf:defsystem "syntrava/workspace-worker"
  :depends-on ("syntrava/store")
  :components ((:file "src/workspace-worker"))
  :in-order-to ((test-op (test-op "syntrava/worker-tests"))))

(asdf:defsystem "syntrava/worker-tests"
  :depends-on ("syntrava/workspace-worker" "fiveam")
  :components ((:file "tests/workspace-worker"))
  :perform (test-op (op system)
             (declare (ignore op system))
             (uiop:symbol-call :syntrava/worker-tests :run-tests)))
