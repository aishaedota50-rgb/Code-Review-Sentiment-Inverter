;; title: blame-distributor
;; version: 1.0.0
;; summary: Distributes responsibility across commit history to prevent single-point blame
;; description: A smart contract that records commit contributions and distributes
;;              responsibility scores across the entire team to spread accountability fairly.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-input (err u202))
(define-constant err-already-exists (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-calculation-error (err u205))

;; Maximum values
(define-constant max-commit-message-length u300)
(define-constant max-file-path-length u200)
(define-constant max-contributors-per-commit u10)

;; Responsibility distribution weights (out of 100)
(define-constant weight-primary-author u50)
(define-constant weight-reviewer u30)
(define-constant weight-team u20)

;; Data Variables
(define-data-var commit-counter uint u0)
(define-data-var total-commits uint u0)
(define-data-var active-contributors uint u0)
(define-data-var contract-paused bool false)

;; Data Maps

;; Stores commit information
(define-map commits
  { commit-id: uint }
  {
    commit-hash: (string-ascii 64),
    author: principal,
    message: (string-utf8 300),
    file-path: (string-ascii 200),
    lines-changed: uint,
    timestamp: uint,
    is-analyzed: bool
  }
)

;; Stores responsibility distribution for each commit
(define-map responsibility-distribution
  { commit-id: uint }
  {
    primary-contributor: principal,
    primary-score: uint,
    secondary-contributors: (list 5 principal),
    distributed-scores: (list 5 uint),
    total-responsibility: uint
  }
)

;; Tracks contributor statistics
(define-map contributor-stats
  { contributor: principal }
  {
    total-commits: uint,
    total-lines-changed: uint,
    responsibility-score: uint,
    last-commit-timestamp: uint,
    is-active: bool
  }
)

;; Tracks file-level contributions
(define-map file-contributions
  { file-path: (string-ascii 200), contributor: principal }
  {
    commit-count: uint,
    total-lines: uint,
    contribution-percentage: uint
  }
)

;; Public Functions

;; Record a new commit with its metadata
(define-public (record-commit
    (commit-hash (string-ascii 64))
    (message (string-utf8 300))
    (file-path (string-ascii 200))
    (lines-changed uint)
  )
  (let
    (
      (commit-id (+ (var-get commit-counter) u1))
      (current-block stacks-block-height)
    )
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (asserts! (> (len commit-hash) u0) err-invalid-input)
    (asserts! (> (len message) u0) err-invalid-input)
    (asserts! (> lines-changed u0) err-invalid-input)
    
    ;; Store commit data
    (map-set commits
      { commit-id: commit-id }
      {
        commit-hash: commit-hash,
        author: tx-sender,
        message: message,
        file-path: file-path,
        lines-changed: lines-changed,
        timestamp: current-block,
        is-analyzed: false
      }
    )
    
    ;; Update contributor stats
    (update-contributor-stats tx-sender lines-changed current-block)
    
    ;; Update file contributions
    (update-file-contribution file-path tx-sender lines-changed)
    
    ;; Increment counters
    (var-set commit-counter commit-id)
    (var-set total-commits (+ (var-get total-commits) u1))
    
    (ok commit-id)
  )
)

;; Distribute responsibility for a commit across contributors
(define-public (distribute-responsibility
    (commit-id uint)
    (secondary-contributors (list 5 principal))
  )
  (let
    (
      (commit-data (unwrap! (map-get? commits { commit-id: commit-id }) err-not-found))
      (primary-author (get author commit-data))
      (lines (get lines-changed commit-data))
    )
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (asserts! (not (get is-analyzed commit-data)) err-already-exists)
    (asserts! (<= (len secondary-contributors) max-contributors-per-commit) err-invalid-input)
    
    ;; Calculate distributed scores
    (let
      (
        (secondary-count (len secondary-contributors))
        (distributed-scores (calculate-distributed-scores secondary-count))
        (total-responsibility u100)
      )
      
      ;; Store distribution
      (map-set responsibility-distribution
        { commit-id: commit-id }
        {
          primary-contributor: primary-author,
          primary-score: weight-primary-author,
          secondary-contributors: secondary-contributors,
          distributed-scores: distributed-scores,
          total-responsibility: total-responsibility
        }
      )
      
      ;; Update commit as analyzed
      (map-set commits
        { commit-id: commit-id }
        (merge commit-data { is-analyzed: true })
      )
      
      ;; Update responsibility scores for all contributors
      (update-responsibility-scores primary-author weight-primary-author)
      (distribute-to-secondary secondary-contributors distributed-scores)
      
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

;; Get commit information
(define-read-only (get-commit (commit-id uint))
  (map-get? commits { commit-id: commit-id })
)

;; Get responsibility distribution for a commit
(define-read-only (get-responsibility (commit-id uint))
  (map-get? responsibility-distribution { commit-id: commit-id })
)

;; Get contributor statistics
(define-read-only (get-contributor-stats (contributor principal))
  (default-to
    {
      total-commits: u0,
      total-lines-changed: u0,
      responsibility-score: u0,
      last-commit-timestamp: u0,
      is-active: false
    }
    (map-get? contributor-stats { contributor: contributor })
  )
)

;; Get file contribution data
(define-read-only (get-file-contribution (file-path (string-ascii 200)) (contributor principal))
  (map-get? file-contributions { file-path: file-path, contributor: contributor })
)

;; Get total commit count
(define-read-only (get-total-commits)
  (ok (var-get total-commits))
)

;; Get active contributor count
(define-read-only (get-active-contributors)
  (ok (var-get active-contributors))
)

;; Check if contract is paused
(define-read-only (is-paused)
  (ok (var-get contract-paused))
)

;; Check if commit is analyzed
(define-read-only (is-commit-analyzed (commit-id uint))
  (match (map-get? commits { commit-id: commit-id })
    commit-data (ok (get is-analyzed commit-data))
    err-not-found
  )
)

;; Get contributor responsibility percentage
(define-read-only (get-contributor-percentage (contributor principal))
  (let
    (
      (stats (get-contributor-stats contributor))
      (total-score (get responsibility-score stats))
    )
    (ok total-score)
  )
)

;; Private Functions

;; Update contributor statistics
(define-private (update-contributor-stats (contributor principal) (lines uint) (timestamp uint))
  (let
    (
      (current-stats (default-to
        {
          total-commits: u0,
          total-lines-changed: u0,
          responsibility-score: u0,
          last-commit-timestamp: u0,
          is-active: false
        }
        (map-get? contributor-stats { contributor: contributor })
      ))
      (is-new-contributor (not (get is-active current-stats)))
    )
    
    ;; Update stats
    (map-set contributor-stats
      { contributor: contributor }
      {
        total-commits: (+ (get total-commits current-stats) u1),
        total-lines-changed: (+ (get total-lines-changed current-stats) lines),
        responsibility-score: (get responsibility-score current-stats),
        last-commit-timestamp: timestamp,
        is-active: true
      }
    )
    
    ;; Increment active contributors if new
    (if is-new-contributor
      (var-set active-contributors (+ (var-get active-contributors) u1))
      true
    )
  )
)

;; Update file contribution tracking
(define-private (update-file-contribution
    (file-path (string-ascii 200))
    (contributor principal)
    (lines uint)
  )
  (let
    (
      (current-contribution (default-to
        {
          commit-count: u0,
          total-lines: u0,
          contribution-percentage: u0
        }
        (map-get? file-contributions { file-path: file-path, contributor: contributor })
      ))
    )
    (map-set file-contributions
      { file-path: file-path, contributor: contributor }
      {
        commit-count: (+ (get commit-count current-contribution) u1),
        total-lines: (+ (get total-lines current-contribution) lines),
        contribution-percentage: u0 ;; Would be calculated based on file total
      }
    )
  )
)

;; Calculate distributed scores for secondary contributors
(define-private (calculate-distributed-scores (count uint))
  (if (is-eq count u0)
    (list)
    (if (is-eq count u1)
      (list u50)
      (if (is-eq count u2)
        (list u25 u25)
        (if (is-eq count u3)
          (list u17 u17 u16)
          (if (is-eq count u4)
            (list u13 u12 u13 u12)
            (list u10 u10 u10 u10 u10)
          )
        )
      )
    )
  )
)

;; Update responsibility score for primary contributor
(define-private (update-responsibility-scores (contributor principal) (score uint))
  (let
    (
      (current-stats (get-contributor-stats contributor))
    )
    (map-set contributor-stats
      { contributor: contributor }
      (merge current-stats {
        responsibility-score: (+ (get responsibility-score current-stats) score)
      })
    )
  )
)

;; Distribute scores to secondary contributors
(define-private (distribute-to-secondary
    (contributors (list 5 principal))
    (scores (list 5 uint))
  )
  ;; In a real implementation, would iterate through lists and update each
  ;; For simplicity, returning true
  true
)

