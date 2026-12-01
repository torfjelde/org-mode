;;; test-org-latex-preview.el --- Preview regressions -*- lexical-binding: t; -*-

;; This file is not part of GNU Emacs.
;; SPDX-License-Identifier: GPL-3.0-or-later

(require 'ert)
(require 'cl-lib)
(require 'org-latex-preview)

(ert-deftest test-org-latex-preview/empty-svg-clears-path-and-retains-errors ()
  (dolist (errors '(nil "Undefined control sequence"))
    (let* ((path (make-temp-file "org-preview-empty-" nil ".svg"))
           (fragment (list :path path :errors errors)))
      (unwind-protect
          (progn
            (with-temp-file path (insert "<svg>\n<g>\n</svg>"))
            (org-latex-preview--svg-make-fg-currentColor fragment)
            (should-not (file-exists-p path))
            (should-not (plist-get fragment :path))
            (should (equal (plist-get fragment :errors)
                           (or errors "Empty SVG image produced."))))
        (when (file-exists-p path) (delete-file path))))))

(ert-deftest test-org-latex-preview/nonempty-svg-retains-path ()
  (let* ((path (make-temp-file "org-preview-visible-" nil ".svg"))
         (fragment (list :path path :errors nil)))
    (unwind-protect
        (progn
          (with-temp-file path
            (insert "<svg>\n<g fill='" org-latex-preview--svg-fg-standin
                    "'><path d='M0 0'/></g>\n</svg>"))
          (org-latex-preview--svg-make-fg-currentColor fragment)
          (should (equal path (plist-get fragment :path)))
          (should (file-exists-p path))
          (with-temp-buffer
            (insert-file-contents path)
            (should (search-forward "currentColor" nil t))))
      (delete-file path))))

(ert-deftest test-org-latex-preview/missing-image-shows-errors-without-caching ()
  (with-temp-buffer
    (insert "$x$")
    (let* ((ov (make-overlay 1 4))
           (org-latex-preview-appearance-options nil)
           (org-latex-preview-process-active-indicator nil)
           (fragment (list :overlay ov :key "empty" :path nil :errors "Bad TeX"))
           (info (list :org-buffer (current-buffer) :place-preview-p t
                       :image-output-type "svg" :cache-location 'temp
                       :fragments (list fragment))))
      (overlay-put ov 'display '(image :type svg :data "obsolete"))
      (cl-letf (((symbol-function 'org-latex-preview--cache-image)
                 (lambda (&rest _) (ert-fail "Missing image must not be cached"))))
        (org-latex-preview--place-images info)
        (should-not (overlay-get ov 'display))
        (should-not (overlay-get ov 'org-preview-image))
        (should (overlay-get ov 'help-echo))
        ;; Export-only processing must skip absent paths too.
        (plist-put info :place-preview-p nil)
        (org-latex-preview--place-images info)))))

(provide 'test-org-latex-preview)
;;; test-org-latex-preview.el ends here
