(require :asdf)
(asdf:load-asd (truename "syntrava.asd"))
;; ASDF PROGRAM-OP invokes UIOP image dump/restore hooks required by GIR.
(sb-int:with-float-traps-masked (:divide-by-zero :invalid :overflow
                                :underflow :inexact)
  (asdf:operate 'asdf:program-op :syntrava))
(let* ((system (asdf:find-system :syntrava))
       (output (first (asdf:output-files (asdf:make-operation 'asdf:program-op)
                                         system)))
       (target (pathname (or (uiop:getenv "SYNTRAVA_OUTPUT") "syntrava"))))
  (unless (equal (truename output) (ignore-errors (truename target)))
    (uiop:copy-file output target)))
