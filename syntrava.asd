(asdf:defsystem "syntrava"
  :description "Native local-first AI workstation"
  :version "0.1.0"
  :license "MIT"
  :depends-on ("cffi")
  :components ((:file "src/desktop")))
