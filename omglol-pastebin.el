;;; omglol-pastebin.el --- Emacs integration with omg.lol pastebin service -*- lexical-binding: t; -*-

;; Copyright (C) 2024

;; Author: Anonymous
;; Version: 1.0.0
;; Package-Requires: ((emacs "26.1") (json "1.4"))
;; Keywords: convenience, tools, pastebin, omg.lol
;; URL: https://github.com/username/omglol-pastebin

;; This file is not part of GNU Emacs.

;; This program is free software; you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.

;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.

;; You should have received a copy of the GNU General Public License
;; along with this program.  If not, see <http://www.gnu.org/licenses/>.

;;; Commentary:

;; This package provides integration with the omg.lol pastebin service,
;; allowing users to create, retrieve, list, and delete pastes directly
;; from Emacs.

;; Key features:
;; - Create/update pastes from selected text or buffer content
;; - Retrieve and view existing pastes
;; - List all pastes for an address  
;; - Delete pastes from within Emacs
;; - Configurable API credentials and address settings
;; - Interactive commands with user-friendly prompts

;; Setup:
;; 1. Install this package
;; 2. Set your omg.lol address: (setq omglol-pastebin-address "your-address")
;; 3. Set your API token: (setq omglol-pastebin-api-token "your-token")
;; 4. Use M-x omglol-pastebin-create to create your first paste

;;; Code:

(require 'url)
(require 'url-http)
(require 'json)

;;; Customization

(defgroup omglol-pastebin nil
  "Integration with omg.lol pastebin service."
  :group 'convenience
  :prefix "omglol-pastebin-")

(defcustom omglol-pastebin-address ""
  "Your omg.lol address (without @)."
  :type 'string
  :group 'omglol-pastebin)

(defcustom omglol-pastebin-api-token ""
  "Your omg.lol API token.
Can be obtained from https://home.omg.lol/account/api"
  :type 'string
  :group 'omglol-pastebin)

(defcustom omglol-pastebin-base-url "https://api.omg.lol"
  "Base URL for omg.lol API."
  :type 'string
  :group 'omglol-pastebin)

(defcustom omglol-pastebin-timeout 30
  "Timeout in seconds for HTTP requests."
  :type 'integer
  :group 'omglol-pastebin)

(defcustom omglol-pastebin-show-url-after-create t
  "Whether to show the paste URL after creating a paste."
  :type 'boolean
  :group 'omglol-pastebin)

;;; Internal Variables

(defvar omglol-pastebin--response-buffer nil
  "Buffer to store HTTP response data.")

;;; Utility Functions

(defun omglol-pastebin--check-config ()
  "Check if required configuration is set."
  (when (string-empty-p omglol-pastebin-address)
    (error "omglol-pastebin-address is not set. Please configure your omg.lol address"))
  (when (string-empty-p omglol-pastebin-api-token)
    (error "omglol-pastebin-api-token is not set. Please configure your API token")))

(defun omglol-pastebin--build-url (endpoint)
  "Build full URL for ENDPOINT."
  (format "%s/address/%s/pastebin%s"
          omglol-pastebin-base-url
          omglol-pastebin-address
          endpoint))

(defun omglol-pastebin--make-headers (&optional with-auth)
  "Create HTTP headers, optionally WITH-AUTH."
  (let ((headers '(("Content-Type" . "application/json"))))
    (when with-auth
      (push (cons "Authorization" (format "Bearer %s" omglol-pastebin-api-token))
            headers))
    headers))

(defun omglol-pastebin--handle-response (buffer callback)
  "Handle HTTP response in BUFFER and call CALLBACK with parsed data."
  (with-current-buffer buffer
    (goto-char (point-min))
    (let ((status-code (progn
                        (re-search-forward "HTTP/[0-9.]+ \\([0-9]+\\)")
                        (string-to-number (match-string 1))))
          (json-start (progn
                       (re-search-forward "\n\n")
                       (point))))
      (if (and (>= status-code 200) (< status-code 300))
          (let* ((json-text (buffer-substring json-start (point-max)))
                 (response-data (condition-case nil
                                   (json-parse-string json-text :object-type 'alist)
                                 (error nil))))
            (funcall callback status-code response-data nil))
        (let ((error-text (buffer-substring json-start (point-max))))
          (funcall callback status-code nil error-text))))
    (kill-buffer buffer)))

(defun omglol-pastebin--http-request (method url headers data callback)
  "Make HTTP request with METHOD to URL with HEADERS and DATA, call CALLBACK when done."
  (let ((url-request-method method)
        (url-request-extra-headers headers)
        (url-request-data (when data (json-encode data))))
    (url-retrieve url 
                  (lambda (_status)
                    (omglol-pastebin--handle-response (current-buffer) callback))
                  nil t)))

;;; API Functions

(defun omglol-pastebin--create-paste (title content callback)
  "Create a paste with TITLE and CONTENT, call CALLBACK when done."
  (omglol-pastebin--check-config)
  (let ((url (omglol-pastebin--build-url "/"))
        (headers (omglol-pastebin--make-headers t))
        (data `((title . ,title) (content . ,(encode-coding-string content 'utf-8)))))
    (omglol-pastebin--http-request "POST" url headers data callback)))

(defun omglol-pastebin--get-paste (paste-name callback)
  "Retrieve paste with PASTE-NAME, call CALLBACK when done."
  (let ((url (omglol-pastebin--build-url (format "/%s" paste-name)))
        (headers (omglol-pastebin--make-headers)))
    (omglol-pastebin--http-request "GET" url headers nil callback)))

(defun omglol-pastebin--list-pastes (callback)
  "List all pastes, call CALLBACK when done."
  (omglol-pastebin--check-config)
  (let ((url (omglol-pastebin--build-url ""))
        (headers (omglol-pastebin--make-headers t)))
    (omglol-pastebin--http-request "GET" url headers nil callback)))

(defun omglol-pastebin--delete-paste (paste-name callback)
  "Delete paste with PASTE-NAME, call CALLBACK when done."
  (omglol-pastebin--check-config)
  (let ((url (omglol-pastebin--build-url (format "/%s" paste-name)))
        (headers (omglol-pastebin--make-headers t)))
    (omglol-pastebin--http-request "DELETE" url headers nil callback)))

;;; Interactive Commands

;;;###autoload
(defun omglol-pastebin-create (title content)
  "Create a new paste with TITLE and CONTENT.
If called interactively, prompts for title and uses current region or buffer."
  (interactive
   (let* ((title (read-string "Paste title: "))
          (content (if (use-region-p)
                      (buffer-substring (region-beginning) (region-end))
                    (buffer-string))))
     (list title content)))
  (omglol-pastebin--create-paste 
   title content
   (lambda (_status-code response-data error-text)
     (if error-text
         (message "Error creating paste: %s" error-text)
       (let ((title (alist-get 'title (alist-get 'response response-data)))
             (message-text (alist-get 'message (alist-get 'response response-data))))
         (message "%s" message-text)
         (when omglol-pastebin-show-url-after-create
           (let ((paste-url (format "https://%s.paste.lol/%s" 
                                   omglol-pastebin-address title)))
             (message "Paste created: %s" paste-url)
             (kill-new paste-url))))))))

;;;###autoload
(defun omglol-pastebin-create-from-buffer ()
  "Create a paste from the current buffer content."
  (interactive)
  (let ((title (read-string "Paste title: " (buffer-name)))
        (content (buffer-string)))
    (omglol-pastebin-create title content)))

;;;###autoload
(defun omglol-pastebin-create-from-region ()
  "Create a paste from the current region."
  (interactive)
  (unless (use-region-p)
    (error "No active region"))
  (let ((title (read-string "Paste title: "))
        (content (buffer-substring (region-beginning) (region-end))))
    (omglol-pastebin-create title content)))

;;;###autoload
(defun omglol-pastebin-get (paste-name)
  "Retrieve and display paste with PASTE-NAME."
  (interactive "sPaste name: ")
  (omglol-pastebin--get-paste 
   paste-name
   (lambda (_status-code response-data error-text)
     (if error-text
         (message "Error retrieving paste: %s" error-text)
       (let* ((paste-data (alist-get 'paste (alist-get 'response response-data)))
              (title (alist-get 'title paste-data))
              (content (alist-get 'content paste-data))
              (modified-on (alist-get 'modified_on paste-data))
              (buffer-name (format "*omg.lol paste: %s*" title)))
         (with-current-buffer (get-buffer-create buffer-name)
           (erase-buffer)
           (insert content)
           (goto-char (point-min))
           (display-buffer (current-buffer)))
         (message "Retrieved paste '%s' (modified: %s)" 
                 title (format-time-string "%Y-%m-%d %H:%M:%S" 
                                         (seconds-to-time (string-to-number modified-on)))))))))

;;;###autoload
(defun omglol-pastebin-list ()
  "List all pastes for the configured address."
  (interactive)
  (omglol-pastebin--list-pastes
   (lambda (_status-code response-data error-text)
     (if error-text
         (message "Error listing pastes: %s" error-text)
       (let ((pastes (alist-get 'pastebin (alist-get 'response response-data)))
             (buffer-name "*omg.lol pastes*"))
         (with-current-buffer (get-buffer-create buffer-name)
           (erase-buffer)
           (insert (format "Pastes for %s:\n\n" omglol-pastebin-address))
           (if (null pastes)
               (insert "No pastes found.")
             (dolist (paste pastes)
               (let ((title (alist-get 'title paste))
                     (modified-on (alist-get 'modified_on paste))
                     (content (alist-get 'content paste)))
                 (insert (format "• %s\n" title))
                 (insert (format "  Modified: %s\n" 
                               (format-time-string "%Y-%m-%d %H:%M:%S" 
                                                 (seconds-to-time (string-to-number modified-on)))))
                 (insert (format "  Preview: %s\n" 
                               (substring content 0 (min 100 (length content)))))
                 (when (> (length content) 100)
                   (insert "  ...\n"))
                 (insert "\n"))))
           (goto-char (point-min))
           (display-buffer (current-buffer)))
         (message "Listed %d pastes" (length pastes)))))))

;;;###autoload
(defun omglol-pastebin-delete (paste-name)
  "Delete paste with PASTE-NAME."
  (interactive "sPaste name to delete: ")
  (when (yes-or-no-p (format "Delete paste '%s'? " paste-name))
    (omglol-pastebin--delete-paste
     paste-name
     (lambda (_status-code response-data error-text)
       (if error-text
           (message "Error deleting paste: %s" error-text)
         (let ((message-text (alist-get 'message (alist-get 'response response-data))))
           (message "%s" message-text)))))))

;;;###autoload
(defun omglol-pastebin-setup ()
  "Interactive setup for omg.lol pastebin configuration."
  (interactive)
  (let ((address (read-string "Your omg.lol address (without @): " omglol-pastebin-address))
        (token (read-string "Your API token: " omglol-pastebin-api-token)))
    (customize-set-variable 'omglol-pastebin-address address)
    (customize-set-variable 'omglol-pastebin-api-token token)
    (message "Configuration saved. You can now use omg.lol pastebin commands.")))

;;; Mode and Keymap

(defvar omglol-pastebin-mode-map
  (let ((map (make-sparse-keymap)))
    (define-key map (kbd "C-c p c") 'omglol-pastebin-create)
    (define-key map (kbd "C-c p b") 'omglol-pastebin-create-from-buffer)
    (define-key map (kbd "C-c p r") 'omglol-pastebin-create-from-region)
    (define-key map (kbd "C-c p g") 'omglol-pastebin-get)
    (define-key map (kbd "C-c p l") 'omglol-pastebin-list)
    (define-key map (kbd "C-c p d") 'omglol-pastebin-delete)
    (define-key map (kbd "C-c p s") 'omglol-pastebin-setup)
    map)
  "Keymap for omglol-pastebin minor mode.")

;;;###autoload
(define-minor-mode omglol-pastebin-mode
  "Minor mode for omg.lol pastebin integration."
  :lighter " omg.lol"
  :keymap omglol-pastebin-mode-map
  :group 'omglol-pastebin)

;;;###autoload
(define-globalized-minor-mode global-omglol-pastebin-mode
  omglol-pastebin-mode
  (lambda () (omglol-pastebin-mode 1))
  :group 'omglol-pastebin)

;;;###autoload
(defun omglol-pastebin-enable-globally ()
  "Enable omglol-pastebin-mode globally."
  (interactive)
  (global-omglol-pastebin-mode 1))

(provide 'omglol-pastebin)

;;; omglol-pastebin.el ends here