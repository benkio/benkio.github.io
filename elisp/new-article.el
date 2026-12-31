;;; new-article.el --- Create a new blog article from the template  -*- lexical-binding: t; -*-

;; Usage: M-x load-file RET elisp/new-article.el RET, then M-x benkio/new-article
;; (or from the shell: emacs --batch -l elisp/new-article.el --eval '(benkio/new-article "My Title")')

(require 'subr-x)

(defvar benkio/articles-dir
  (expand-file-name "articles/"
                    (file-name-directory
                     (directory-file-name
                      (file-name-directory (or load-file-name buffer-file-name default-directory)))))
  "Directory containing the articles and `articleTemplate.org.orig'.")

(defun benkio/article-file-name (title &optional time)
  "Return the file name (no directory) for an article TITLE: YYYY-MM-DD-PascalCase.org."
  (format "%s-%s.org"
          (format-time-string "%Y-%m-%d" time)
          (mapconcat #'capitalize
                     (split-string (replace-regexp-in-string "[^[:alnum:] ]" "" title) " " t)
                     "")))

(defun benkio/new-article (title)
  "Create a new article titled TITLE from the template and open it.
Fills in the title (TITLE, DESCRIPTION, KEYWORDS, main heading) and the
creation date, then visits the new file."
  (interactive "sArticle title: ")
  (let* ((title (string-trim title))
         (template (expand-file-name "articleTemplate.org.orig" benkio/articles-dir))
         (target (expand-file-name (benkio/article-file-name title) benkio/articles-dir))
         (created (format-time-string "<%Y-%m-%d %a>")))
    (when (string-empty-p title) (user-error "Title cannot be empty"))
    (when (file-exists-p target) (user-error "Article already exists: %s" target))
    (with-temp-buffer
      (insert-file-contents template)
      (dolist (pair `(("^#\\+TITLE: Title$" . ,(concat "#+TITLE: " title))
                      ("^#\\+DESCRIPTION: Title$" . ,(concat "#+DESCRIPTION: " title))
                      ("^#\\+KEYWORDS: Title$" . ,(concat "#+KEYWORDS: " title))
                      ("^\\* Title$" . ,(concat "* " title))
                      ("^\\(  \\)?\\*Created: \\*$" . ,(concat "  *Created: " created "*"))))
        (goto-char (point-min))
        (unless (re-search-forward (car pair) nil t)
          (error "Template pattern not found: %s" (car pair)))
        (replace-match (cdr pair) t t))
      (write-region nil nil target nil 'silent))
    (if noninteractive
        (message "Created %s" target)
      (find-file target))
    target))

(provide 'new-article)
;;; new-article.el ends here
