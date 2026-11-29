(asdf:defsystem "syntrava"
  :description "Native local-first AI workstation"
  :version "0.1.0"
  :license "MIT"
  :depends-on ("cl-gtk4" "cl-gtk4.adw")
  :components ((:file "src/desktop"))
  :build-operation "program-op"
  :build-pathname "syntrava"
  :entry-point "syntrava/desktop:main")
