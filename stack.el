;;; stack.el --- Magit integration for stack CLI -*- lexical-binding: t -*-

(require 'magit)
(require 'transient)

(defvar stack-executable "stack"
  "Path to the stack executable.")

;; Helper to run stack commands

(defun stack--run (&rest args)
  "Run stack with ARGS asynchronously."
  (let ((default-directory (magit-toplevel)))
    (apply #'start-process "stack" "*stack*" stack-executable args)
    (magit-refresh)))

(defun stack--run-sync (&rest args)
  "Run stack with ARGS synchronously, returning output."
  (let ((default-directory (magit-toplevel)))
    (with-temp-buffer
      (apply #'call-process stack-executable nil t nil args)
      (buffer-string))))

;; Core commands

(defun stack-new (branch-name)
  "Create a new stacked branch with BRANCH-NAME."
  (interactive "sNew branch name: ")
  (stack--run "new" branch-name))

(defun stack-switch (branch-name)
  "Switch to a stacked branch."
  (interactive
   (list (magit-read-branch "Switch to branch")))
  (stack--run "switch" branch-name))

(defun stack-submit ()
  "Push current branch and create/update PR."
  (interactive)
  (let ((default-directory (magit-toplevel))
        (compile-command (concat stack-executable " submit")))
    (compile compile-command t)))

(defun stack-restack ()
  "Rebase all child branches onto current branch."
  (interactive)
  (stack--run "restack"))

(defun stack-amend ()
  "Amend current commit and restack children."
  (interactive)
  (stack--run "amend"))

(defun stack-log ()
  "Display the current PR stack tree."
  (interactive)
  (let* ((default-directory (magit-toplevel))
         (output (stack--run-sync "log")))
    (with-current-buffer (get-buffer-create "*stack-log*")
      (read-only-mode -1)
      (erase-buffer)
      (insert output)
      (goto-char (point-min))
      (special-mode)
      (display-buffer (current-buffer)))))

(defun stack-land ()
  "Land current branch and ancestors into main."
  (interactive)
  (let ((default-directory (magit-toplevel))
        (compile-command (concat stack-executable " land")))
    (compile compile-command t)))  ; t = comint mode for interaction

;; Transient menu

(transient-define-prefix stack-transient ()
  "Stack commands for PR stacking."
  ["Stack Commands"
   ("n" "New branch" stack-new)
   ("s" "Switch branch" stack-switch)
   ("p" "Submit PR" stack-submit)
   ("r" "Restack children" stack-restack)
   ("a" "Amend + restack" stack-amend)
   ("l" "Log stack" stack-log)
   ("L" "Land into main" stack-land)])

;; Add to Magit dispatch

(with-eval-after-load 'magit
  (transient-append-suffix 'magit-dispatch "!"
    '("S" "Stack" stack-transient)))

(provide 'stack)
;;; stack.el ends here
