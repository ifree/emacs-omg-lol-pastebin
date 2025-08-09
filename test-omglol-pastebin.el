;;; test-omglol-pastebin.el --- Test script for omglol-pastebin package -*- lexical-binding: t; -*-

;;; Commentary:
;; Basic test script to validate omglol-pastebin functionality

;;; Code:

(require 'omglol-pastebin)

;; Test 1: Check that custom variables are defined
(message "Testing custom variables...")
(unless (boundp 'omglol-pastebin-address)
  (error "omglol-pastebin-address not defined"))
(unless (boundp 'omglol-pastebin-api-token)
  (error "omglol-pastebin-api-token not defined"))
(unless (boundp 'omglol-pastebin-base-url)
  (error "omglol-pastebin-base-url not defined"))
(message "✓ Custom variables defined")

;; Test 2: Check that interactive commands are defined
(message "Testing interactive commands...")
(unless (fboundp 'omglol-pastebin-create)
  (error "omglol-pastebin-create not defined"))
(unless (fboundp 'omglol-pastebin-get)
  (error "omglol-pastebin-get not defined"))
(unless (fboundp 'omglol-pastebin-list)
  (error "omglol-pastebin-list not defined"))
(unless (fboundp 'omglol-pastebin-delete)
  (error "omglol-pastebin-delete not defined"))
(unless (fboundp 'omglol-pastebin-setup)
  (error "omglol-pastebin-setup not defined"))
(message "✓ Interactive commands defined")

;; Test 3: Check internal utility functions
(message "Testing utility functions...")
(unless (fboundp 'omglol-pastebin--build-url)
  (error "omglol-pastebin--build-url not defined"))
(unless (fboundp 'omglol-pastebin--make-headers)
  (error "omglol-pastebin--make-headers not defined"))
(message "✓ Utility functions defined")

;; Test 4: Test URL building (without making actual requests)
(message "Testing URL building...")
(setq omglol-pastebin-address "test-user")
(let ((url (omglol-pastebin--build-url "/test")))
  (unless (string-match "api\\.omg\\.lol/address/test-user/pastebin/test" url)
    (error "URL building failed: %s" url)))
(message "✓ URL building works")

;; Test 5: Test header creation
(message "Testing header creation...")
(let ((headers-no-auth (omglol-pastebin--make-headers))
      (headers-with-auth (omglol-pastebin--make-headers t)))
  (unless (assoc "Content-Type" headers-no-auth)
    (error "Content-Type header missing"))
  (unless (assoc "Content-Type" headers-with-auth)
    (error "Content-Type header missing in auth headers"))
  (when (assoc "Authorization" headers-no-auth)
    (error "Authorization header should not be present without auth"))
  (unless (assoc "Authorization" headers-with-auth)
    (error "Authorization header missing with auth enabled")))
(message "✓ Header creation works")

;; Test 6: Test minor mode
(message "Testing minor mode...")
(unless (fboundp 'omglol-pastebin-mode)
  (error "omglol-pastebin-mode not defined"))
(unless (fboundp 'global-omglol-pastebin-mode)
  (error "global-omglol-pastebin-mode not defined"))
(message "✓ Minor mode defined")

(message "All tests passed! ✅")
(message "Package is ready for use.")

;;; test-omglol-pastebin.el ends here