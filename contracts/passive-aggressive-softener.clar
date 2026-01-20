;; title: passive-aggressive-softener
;; version: 1.0.0
;; summary: Transforms harsh code review feedback into constructive encouragement with emoji enhancement
;; description: A smart contract that accepts code review comments and softens them by adding
;;              positive emoji and encouraging language to shield developer egos and maintain morale.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-comment (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-unauthorized (err u104))

;; Maximum length for comments (500 characters)
(define-constant max-comment-length u500)

;; Emoji enhancements (using ASCII representations)
(define-constant emoji-heart "<3")
(define-constant emoji-sparkles "*")
(define-constant emoji-thumbs-up "+1")
(define-constant emoji-smile ":)")
(define-constant emoji-star "*")

;; Data Variables
(define-data-var comment-counter uint u0)
(define-data-var total-transformations uint u0)
(define-data-var contract-paused bool false)

;; Data Maps
;; Stores original comments with metadata
(define-map comments
  { comment-id: uint }
  {
    author: principal,
    original-text: (string-utf8 500),
    target-file: (string-ascii 200),
    created-at: uint,
    is-transformed: bool
  }
)

;; Stores softened/transformed comments
(define-map transformed-comments
  { comment-id: uint }
  {
    softened-text: (string-utf8 600),
    emoji-count: uint,
    transformed-by: principal,
    transformed-at: uint
  }
)

;; Tracks user statistics
(define-map user-stats
  { user: principal }
  {
    comments-submitted: uint,
    comments-transformed: uint,
    last-activity: uint
  }
)

;; Public Functions

;; Submit a new code review comment for softening
(define-public (submit-comment (comment-text (string-utf8 500)) (target-file (string-ascii 200)))
  (let
    (
      (comment-id (+ (var-get comment-counter) u1))
      (current-block stacks-block-height)
      (text-length (len comment-text))
    )
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (asserts! (> text-length u0) err-invalid-comment)
    (asserts! (<= text-length max-comment-length) err-invalid-comment)
    
    ;; Store original comment
    (map-set comments
      { comment-id: comment-id }
      {
        author: tx-sender,
        original-text: comment-text,
        target-file: target-file,
        created-at: current-block,
        is-transformed: false
      }
    )
    
    ;; Update user stats
    (update-user-stats-submission tx-sender current-block)
    
    ;; Increment counter
    (var-set comment-counter comment-id)
    
    (ok comment-id)
  )
)

;; Transform a comment by adding emoji and encouraging language
(define-public (transform-comment (comment-id uint))
  (let
    (
      (comment-data (unwrap! (map-get? comments { comment-id: comment-id }) err-not-found))
      (current-block stacks-block-height)
      (original-text (get original-text comment-data))
    )
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (asserts! (not (get is-transformed comment-data)) err-already-exists)
    
    ;; Create softened version (simplified - in production would use more complex logic)
    (let
      (
        (softened (generate-softened-text original-text))
        (emoji-additions u3)
      )
      
      ;; Store transformed comment
      (map-set transformed-comments
        { comment-id: comment-id }
        {
          softened-text: softened,
          emoji-count: emoji-additions,
          transformed-by: tx-sender,
          transformed-at: current-block
        }
      )
      
      ;; Update original comment status
      (map-set comments
        { comment-id: comment-id }
        (merge comment-data { is-transformed: true })
      )
      
      ;; Update statistics
      (update-user-stats-transformation tx-sender current-block)
      (var-set total-transformations (+ (var-get total-transformations) u1))
      
      (ok true)
    )
  )
)

;; Toggle contract pause (owner only)
(define-public (toggle-pause)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused (not (var-get contract-paused)))
    (ok (var-get contract-paused))
  )
)

;; Read-Only Functions

;; Get original comment by ID
(define-read-only (get-comment (comment-id uint))
  (map-get? comments { comment-id: comment-id })
)

;; Get transformed comment by ID
(define-read-only (get-transformed-comment (comment-id uint))
  (map-get? transformed-comments { comment-id: comment-id })
)

;; Get both original and transformed versions
(define-read-only (get-comment-full (comment-id uint))
  (let
    (
      (original (map-get? comments { comment-id: comment-id }))
      (transformed (map-get? transformed-comments { comment-id: comment-id }))
    )
    (ok {
      original: original,
      transformed: transformed
    })
  )
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (default-to
    {
      comments-submitted: u0,
      comments-transformed: u0,
      last-activity: u0
    }
    (map-get? user-stats { user: user })
  )
)

;; Get total comment count
(define-read-only (get-comment-count)
  (ok (var-get comment-counter))
)

;; Get total transformation count
(define-read-only (get-transformation-count)
  (ok (var-get total-transformations))
)

;; Check if contract is paused
(define-read-only (is-paused)
  (ok (var-get contract-paused))
)

;; Check if comment is transformed
(define-read-only (is-comment-transformed (comment-id uint))
  (match (map-get? comments { comment-id: comment-id })
    comment-data (ok (get is-transformed comment-data))
    err-not-found
  )
)

;; Private Functions

;; Generate softened text (simplified version)
(define-private (generate-softened-text (original (string-utf8 500)))
  ;; In a real implementation, this would use more complex string manipulation
  ;; For now, we add encouraging prefix
  (concat u"* Great effort! " original)
)

;; Update user stats on comment submission
(define-private (update-user-stats-submission (user principal) (current-block uint))
  (let
    (
      (current-stats (default-to
        {
          comments-submitted: u0,
          comments-transformed: u0,
          last-activity: u0
        }
        (map-get? user-stats { user: user })
      ))
    )
    (map-set user-stats
      { user: user }
      (merge current-stats {
        comments-submitted: (+ (get comments-submitted current-stats) u1),
        last-activity: current-block
      })
    )
  )
)

;; Update user stats on comment transformation
(define-private (update-user-stats-transformation (user principal) (current-block uint))
  (let
    (
      (current-stats (default-to
        {
          comments-submitted: u0,
          comments-transformed: u0,
          last-activity: u0
        }
        (map-get? user-stats { user: user })
      ))
    )
    (map-set user-stats
      { user: user }
      (merge current-stats {
        comments-transformed: (+ (get comments-transformed current-stats) u1),
        last-activity: current-block
      })
    )
  )
)

