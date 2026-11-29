(require :asdf)
(asdf:load-asd (truename "syntrava.asd"))
(asdf:load-system :syntrava)
(sb-ext:save-lisp-and-die (or (uiop:getenv "SYNTRAVA_OUTPUT") "syntrava")
                          :toplevel #'syntrava/desktop:main
                          :executable t)
