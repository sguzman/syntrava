;;;; First native window. No application state or provider integration.
(defpackage #:syntrava/desktop
  (:use #:cl)
  (:export #:main))
(in-package #:syntrava/desktop)

(cffi:define-foreign-library gtk
  (:unix "libgtk-4.so.1"))
(cffi:define-foreign-library adwaita
  (:unix "libadwaita-1.so.0"))
(cffi:define-foreign-library gio
  (:unix "libgio-2.0.so.0"))
(cffi:define-foreign-library glib
  (:unix "libglib-2.0.so.0"))
(cffi:define-foreign-library gobject
  (:unix "libgobject-2.0.so.0"))

(cffi:defcfun ("adw_application_new" application-new) :pointer
  (id :string) (flags :int))
(cffi:defcfun ("adw_application_window_new" window-new) :pointer
  (application :pointer))
(cffi:defcfun ("adw_application_window_set_content" window-content) :void
  (window :pointer) (child :pointer))
(cffi:defcfun ("gtk_window_set_title" window-title) :void
  (window :pointer) (title :string))
(cffi:defcfun ("gtk_window_set_default_size" window-size) :void
  (window :pointer) (width :int) (height :int))
(cffi:defcfun ("gtk_label_new" label-new) :pointer (text :string))
(cffi:defcfun ("gtk_window_present" window-present) :void (window :pointer))
(cffi:defcfun ("gtk_widget_get_mapped" widget-mapped) :int (widget :pointer))
(cffi:defcfun ("gtk_widget_get_width" widget-width) :int (widget :pointer))
(cffi:defcfun ("gtk_widget_get_height" widget-height) :int (widget :pointer))
(cffi:defcfun ("g_application_run" application-run) :int
  (application :pointer) (argc :int) (argv :pointer))
(cffi:defcfun ("g_application_quit" application-quit) :void (application :pointer))
(cffi:defcfun ("g_signal_connect_data" signal-connect) :unsigned-long
  (instance :pointer) (signal :string) (callback :pointer)
  (data :pointer) (destroy :pointer) (flags :int))
(cffi:defcfun ("g_timeout_add" timeout-add) :unsigned-int
  (milliseconds :unsigned-int) (callback :pointer) (data :pointer))
(cffi:defcfun ("g_object_unref" object-unref) :void (object :pointer))

(defvar *window* (cffi:null-pointer))
(defvar *smoke* nil)
(defvar *smoke-passed* nil)
(defvar *callback-failed* nil)
(defvar *smoke-attempts* 0)

(cffi:defcallback check-window :int ((application :pointer))
  ;; Never unwind a Lisp condition across a native callback.
  (handler-case
      (let ((mapped (and (not (cffi:null-pointer-p *window*))
                         (plusp (widget-mapped *window*))
                         (plusp (widget-width *window*))
                         (plusp (widget-height *window*)))))
        (incf *smoke-attempts*)
        (cond
          (mapped
           (setf *smoke-passed* t)
           (format t "SYNTRAVA_NATIVE_WINDOW PASS ~Dx~D~%"
                   (widget-width *window*) (widget-height *window*))
           (finish-output)
           (application-quit application)
           0)
          ((>= *smoke-attempts* 50)
           (format *error-output* "Native window did not map.~%")
           (application-quit application)
           0)
          (t 1)))
    (error (condition)
      (setf *callback-failed* t)
      (format *error-output* "Native smoke callback: ~A~%" condition)
      (application-quit application)
      0)))

(cffi:defcallback activate :void ((application :pointer) (data :pointer))
  (declare (ignore data))
  (handler-case
      (progn
        (setf *window* (window-new application))
        (window-title *window* "Syntrava")
        (window-size *window* 960 640)
        (window-content *window* (label-new "Syntrava · Native workstation"))
        (window-present *window*)
        (when *smoke*
          (timeout-add 100 (cffi:callback check-window) application)))
    (error (condition)
      (setf *callback-failed* t)
      (format *error-output* "Native activation: ~A~%" condition)
      (application-quit application))))

(defun run-native-application ()
  "Load native libraries and run one GTK application on the main thread."
  (setf *window* (cffi:null-pointer)
        *smoke* (member "--smoke" (uiop:command-line-arguments) :test #'string=)
        *smoke-passed* nil
        *callback-failed* nil
        *smoke-attempts* 0)
  (cffi:use-foreign-library glib)
  (cffi:use-foreign-library gobject)
  (cffi:use-foreign-library gio)
  (cffi:use-foreign-library gtk)
  (cffi:use-foreign-library adwaita)
  ;; G_APPLICATION_NON_UNIQUE for disposable smoke only.
  (let ((application (application-new "io.github.sguzman.Syntrava"
                                      (if *smoke* 32 0))))
    (when (cffi:null-pointer-p application)
      (error "Failed to construct native application."))
    (let ((status
            (unwind-protect
                 (progn
                   (signal-connect application "activate" (cffi:callback activate)
                                   (cffi:null-pointer) (cffi:null-pointer) 0)
                   (application-run application 0 (cffi:null-pointer)))
              (object-unref application))))
      (if (or *callback-failed*
              (and *smoke* (not *smoke-passed*)))
          1
          status))))

(defun main ()
  "Use the native C floating-point environment during the GTK lifecycle."
  ;; GTK/GSK and display drivers expect IEEE exceptions to be masked.
  ;; Restore SBCL's previous trap state when leaving this native boundary.
  ;; Do not apply this policy to future domain or background worker code.
  (uiop:quit
   (sb-int:with-float-traps-masked (:divide-by-zero :invalid :overflow
                                    :underflow :inexact)
     (run-native-application))))

