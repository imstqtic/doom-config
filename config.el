;; -*- lexical-binding: t; -*-

(setq doom-font (font-spec :family "IBM Plex Mono" :size 19 :weight 'Medium)
      
      doom-variable-pitch-font (font-spec :family "IBM Plex Mono" :size 20))

(setq doom-theme 'doom-flatwhite)

;; set transparency
(set-frame-parameter (selected-frame) 'alpha '(97 97))
(add-to-list 'default-frame-alist '(alpha 97 97))

(setq org-columns-default-format "%50ITEM(Task) %10TODO %10TAGS %10Effort(Effort){:} %10CLOCKSUM")

(use-package all-the-icons
  :if (display-graphic-p))

(when (display-graphic-p)
  (require 'all-the-icons))

(require 'org-superstar)
(add-hook 'org-mode-hook (lambda () (org-superstar-mode 1)))

(use-package! org-fragtog
:after org
:hook (org-mode . org-fragtog-mode)
:config
)

(use-package org-journal
  :ensure t
  :defer t
  :init
  ;; Change default prefix key; needs to be set before loading org-journal
  (setq org-journal-prefix-key "C-c j ")
  :bind
  ("C-c j" . org-journal-new-entry)
  :config
  (setq org-journal-dir "~/Coffeehouse/Admin/Journal/"
        org-journal-date-format "%A, %d %B %Y"))

(setq org-directory "~/Coffeehouse/Admin")
(setq org-default-notes-file "~/Coffeehouse/Admin/refile.org")

;; I use C-c c to start capture mode
(global-set-key (kbd "C-c c") 'org-capture)

;; This is the main org-capture templates list.
;; The journal template is added by the org-journal block above.
(setq org-capture-templates
      '(("t" "todo" entry (file "~/Coffeehouse/Admin/refile.org")
         "* TODO %?\n%U\n%a\n" :clock-in t :clock-resume t)))

;; Remove empty LOGBOOK drawers on clock out
(defun bh/remove-empty-drawer-on-clock-out ()
  (interactive)
  (save-excursion
    (beginning-of-line 0)
    (org-remove-empty-drawer-at "LOGBOOK" (point))))

(add-hook 'org-clock-out-hook 'bh/remove-empty-drawer-on-clock-out 'append)

;; List your agenda files to include in the export
(setq org-agenda-files
      '("~/Coffeehouse/Admin/gr12.org"
        "~/Coffeehouse/Admin/refile.org"
        "~/Coffeehouse/Admin/language.org"
        "~/Coffeehouse/Admin/habits.org"
        "~/Coffeehouse/Admin/planner.org"))

;; Export settings
(setq org-icalendar-include-todo t
      org-icalendar-use-deadline '(event-if-todo event-if-not-todo)
      org-icalendar-use-scheduled '(event-if-todo event-if-not-todo)
      org-icalendar-store-UID t
      org-icalendar-timezone "America/New_York"
      org-icalendar-date-time-format "%Y%m%dT%H%M%S"
      org-icalendar-combined-agenda-file "~/org-agenda.ics"
      org-icalendar-include-body t
      org-icalendar-export-headlines 'all
      org-icalendar-exclude-tags '("noexport"))

;; Automatically export to ICS after saving an agenda file
(defun my/org-auto-export-ics ()
  "Export org-agenda-files to combined .ics after saving."
  (when (member (buffer-file-name) (mapcar #'expand-file-name org-agenda-files))
    (org-icalendar-export-to-ics t)))

(add-hook 'after-save-hook #'my/org-auto-export-ics)

;; Fix the exported ICS file for proper DTSTART/DTEND format
(defun fix-org-ics-after-export (ics-file)
  "Fix bad DTSTART/DTEND lines in exported ICS-FILE."
  (when (file-exists-p ics-file)
    (with-temp-buffer
      (insert-file-contents ics-file)
      (goto-char (point-min))
      (while (re-search-forward "^\\(DTSTART\\|DTEND\\)\\([0-9T]+\\)$" nil t)
        (replace-match "\\1:\\2"))
      (write-region (point-min) (point-max) ics-file))))

(add-hook 'org-icalendar-after-save-hook #'fix-org-ics-after-export)

;; Optional: open the ICS file in macOS Calendar after export
(defun my/open-ics-calendar ()
  "Open the exported ICS file with macOS Calendar."
  (interactive)
  (when (file-exists-p org-icalendar-combined-agenda-file)
    (start-process "open-ics" nil "open" "-a" "Calendar" org-icalendar-combined-agenda-file)))

;; Optional keybinding to export and open ICS manually (leader + o e)
(map! :leader
      :desc "Export Org to ICS and open Calendar"
      "o e" (lambda ()
              (interactive)
              (org-icalendar-export-to-ics t)
              (my/open-ics-calendar)))

(defun my/toggle-side-planner-org-buffer ()
  "Toggle `~/Coffeehouse/Admin/planner.org` in a side buffer."
  (interactive)
  (my/toggle-side-buffer-with-file "~/Coffeehouse/Admin/planner.org" 54))

(defun my/buffer-visible-p (buffer)
  "Check if a given BUFFER is visible in any window. BUFFER is a string."
  (or (eq buffer (window-buffer (selected-window))) (get-buffer-window buffer)))

(defun my/display-buffer-in-side-window (buffer width)
  "Display BUFFER in a side window with a specified width."
  (select-window
   (display-buffer-in-side-window
    buffer
    (list (cons 'side 'right)
          (cons 'slot 0)
          (cons 'window-width width)
          (cons 'window-parameters (list (cons 'no-delete-other-windows t)
                                         (cons 'no-other-window nil)))))))

(defun my/remove-window-with-buffer (the-buffer-name)
  "Remove the window containing the buffer THE-BUFFER-NAME."
  (mapc (lambda (window)
          (when (string-equal (buffer-name (window-buffer window)) the-buffer-name)
            (delete-window window)))
        (window-list (selected-frame))))

(defun my/toggle-side-buffer-with-file (file-path width)
  "Toggle FILE-PATH in a side buffer. The buffer is opened in a side window so it can't be accidentally removed."
  (interactive)
  (let ((fname (file-name-nondirectory file-path)))
    (if (my/buffer-visible-p fname)
        (my/remove-window-with-buffer fname)
      (my/display-buffer-in-side-window
       (save-window-excursion
         (find-file file-path)
         (current-buffer))
       width))))

;; Set up a keybinding for the function
(global-set-key (kbd "C-x p") 'my/toggle-side-planner-org-buffer)

(use-package org-roam
  :ensure t
  :init
  (setq org-roam-v2-ack t)
  :custom
  (org-roam-directory "~/Academy/Roam")
  (org-roam-completion-everywhere t)
  :bind (("C-c n l" . org-roam-buffer-toggle)
         ("C-c n f" . org-roam-node-find)
         ("C-c n i" . org-roam-node-insert)
         :map org-mode-map
         ("C-M-i" . completion-at-point)
         :map org-roam-dailies-map
         ("Y" . org-roam-dailies-capture-yesterday)
         ("T" . org-roam-dailies-capture-tomorrow))
  :bind-keymap
  ("C-c n d" . org-roam-dailies-map)
  :config
  (require 'org-roam-dailies) ;; Ensure the keymap is available
  (org-roam-db-autosync-mode))

(use-package! websocket
    :after org-roam)

(use-package! org-roam-ui
    :after org-roam ;; or :after org
;;         normally we'd recommend hooking orui after org-roam, but since org-roam does not have
;;         a hookable mode anymore, you're advised to pick something yourself
;;         if you don't care about startup time, use
;;  :hook (after-init . org-roam-ui-mode)
    :config
    (setq org-roam-ui-sync-theme t
          org-roam-ui-follow t
          org-roam-ui-update-on-save t
          org-roam-ui-open-on-start t))

(setq lsp-tex-server 'digestif)

(map! :map cdlatex-mode-map

      :i "TAB" #'cdlatex-tab)

(after! org
  (add-to-list 'org-latex-packages-alist '("" "amsmath" t))
  (add-to-list 'org-latex-packages-alist '("" "amssymb" t))
  (add-to-list 'org-latex-packages-alist '("" "mathtools" t))
  (add-to-list 'org-latex-packages-alist '("" "mathrsfs" t)))

(add-hook 'org-mode-hook #'xenops-mode)

(setq xenops-math-image-scale-factor 0.8
      xenops-reveal-on-entry t)

(set-face-attribute 'default nil :font "Hack Nerd Font Mono")

(setq doom-modeline-icon t)

(use-package treemacs
  :ensure t
  :defer t
  :init
  (with-eval-after-load 'winum
    (define-key winum-keymap (kbd "M-0") #'treemacs-select-window))
  :config
  (progn
    (setq treemacs-buffer-name-function            #'treemacs-default-buffer-name
          treemacs-buffer-name-prefix              " *Treemacs-Buffer-"
          treemacs-collapse-dirs                   (if treemacs-python-executable 3 0)
          treemacs-deferred-git-apply-delay        0.5
          treemacs-directory-name-transformer      #'identity
          treemacs-display-in-side-window          t
          treemacs-eldoc-display                   'simple
          treemacs-file-event-delay                2000
          treemacs-file-extension-regex            treemacs-last-period-regex-value
          treemacs-file-follow-delay               0.2
          treemacs-file-name-transformer           #'identity
          treemacs-follow-after-init               t
          treemacs-expand-after-init               t
          treemacs-find-workspace-method           'find-for-file-or-pick-first
          treemacs-git-command-pipe                ""
          treemacs-goto-tag-strategy               'refetch-index
          treemacs-header-scroll-indicators        '(nil . "^^^^^^")
          treemacs-hide-dot-git-directory          t
          treemacs-indentation                     2
          treemacs-indentation-string              " "
          treemacs-is-never-other-window           nil
          treemacs-max-git-entries                 5000
          treemacs-missing-project-action          'ask
          treemacs-move-files-by-mouse-dragging    t
          treemacs-move-forward-on-expand          nil
          treemacs-no-png-images                   nil
          treemacs-no-delete-other-windows         t
          treemacs-project-follow-cleanup          nil
          treemacs-persist-file                    (expand-file-name ".cache/treemacs-persist" user-emacs-directory)
          treemacs-position                        'left
          treemacs-read-string-input               'from-child-frame
          treemacs-recenter-distance               0.1
          treemacs-recenter-after-file-follow      nil
          treemacs-recenter-after-tag-follow       nil
          treemacs-recenter-after-project-jump     'always
          treemacs-recenter-after-project-expand   'on-distance
          treemacs-litter-directories              '("/node_modules" "/.venv" "/.cask")
          treemacs-project-follow-into-home        nil
          treemacs-show-cursor                     nil
          treemacs-show-hidden-files               t
          treemacs-silent-filewatch                nil
          treemacs-silent-refresh                  nil
          treemacs-sorting                         'alphabetic-asc
          treemacs-select-when-already-in-treemacs 'move-back
          treemacs-space-between-root-nodes        t
          treemacs-tag-follow-cleanup              t
          treemacs-tag-follow-delay                1.5
          treemacs-text-scale                      nil
          treemacs-user-mode-line-format           nil
          treemacs-user-header-line-format         nil
          treemacs-wide-toggle-width               70
          treemacs-width                           35
          treemacs-width-increment                 1
          treemacs-width-is-initially-locked       t
          treemacs-workspace-switch-cleanup        nil)

    ;; The default width and height of the icons is 22 pixels. If you are
    ;; using a Hi-DPI display, uncomment this to double the icon size.
    ;;(treemacs-resize-icons 44)

    (treemacs-follow-mode t)
    (treemacs-filewatch-mode t)
    (treemacs-fringe-indicator-mode 'always)
    (when treemacs-python-executable
      (treemacs-git-commit-diff-mode t))

    (pcase (cons (not (null (executable-find "git")))
                 (not (null treemacs-python-executable)))
      (`(t . t)
       (treemacs-git-mode 'deferred))
      (`(t . _)
       (treemacs-git-mode 'simple)))

    (treemacs-hide-gitignored-files-mode nil))
  :bind
  (:map global-map
        ("M-0"       . treemacs-select-window)
        ("C-x t 1"   . treemacs-delete-other-windows)
        ("C-x t t"   . treemacs)
        ("C-x t d"   . treemacs-select-directory)
        ("C-x t B"   . treemacs-bookmark)
        ("C-x t C-t" . treemacs-find-file)
        ("C-x t M-t" . treemacs-find-tag)))

(use-package treemacs-evil
  :after (treemacs evil)
  :ensure t)

(use-package treemacs-projectile
  :after (treemacs projectile)
  :ensure t)

(use-package treemacs-icons-dired
  :hook (dired-mode . treemacs-icons-dired-enable-once)
  :ensure t)

(use-package treemacs-magit
  :after (treemacs magit)
  :ensure t)

(use-package treemacs-persp ;;treemacs-perspective if you use perspective.el vs. persp-mode
  :after (treemacs persp-mode) ;;or perspective vs. persp-mode
  :ensure t
  :config (treemacs-set-scope-type 'Perspectives))

(use-package treemacs-tab-bar ;;treemacs-tab-bar if you use tab-bar-mode
  :after (treemacs)
  :ensure t
  :config (treemacs-set-scope-type 'Tabs))

(treemacs-start-on-boot)
