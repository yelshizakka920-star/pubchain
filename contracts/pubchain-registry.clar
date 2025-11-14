;; PubChain - Blockchain Research Publication Registry
;; A decentralized system for immutably timestamping and registering research papers

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-paused (err u105))
(define-constant err-invalid-version (err u106))
(define-constant err-invalid-citation (err u107))

;; Data Variables
(define-data-var paper-counter uint u0)
(define-data-var citation-counter uint u0)
(define-data-var contract-paused bool false)
(define-data-var registration-fee uint u1000000) ;; 1 STX in microSTX

;; Data Maps

;; Main paper registry - stores complete paper metadata
(define-map papers
  { paper-id: uint }
  {
    title-hash: (buff 32),
    abstract-hash: (buff 32),
    content-hash: (string-ascii 64),
    author: principal,
    co-authors: (list 10 principal),
    publication-timestamp: uint,
    registration-block: uint,
    version: uint,
    previous-version-id: (optional uint),
    peer-review-status: uint,
    citation-count: uint,
    access-level: uint,
    category: (string-ascii 50),
    keywords: (list 10 (string-ascii 30)),
    is-active: bool
  }
)

;; Author profile and publication tracking
(define-map authors
  { author: principal }
  {
    total-papers: uint,
    total-citations: uint,
    first-publication-block: uint,
    reputation-score: uint,
    is-verified: bool
  }
)

;; Paper to author mapping for quick lookups
(define-map paper-authors
  { paper-id: uint, author-index: uint }
  { author: principal }
)

;; Citation relationships
(define-map citations
  { citation-id: uint }
  {
    citing-paper-id: uint,
    cited-paper-id: uint,
    citation-timestamp: uint,
    citation-block: uint
  }
)

;; Track citations between papers
(define-map paper-citations
  { citing-id: uint, cited-id: uint }
  { exists: bool }
)

;; Access control for restricted papers
(define-map paper-access
  { paper-id: uint, reader: principal }
  { can-access: bool }
)

;; Paper versions tracking
(define-map paper-versions
  { original-id: uint }
  { latest-version-id: uint, version-count: uint }
)

;; Category statistics
(define-map category-stats
  { category: (string-ascii 50) }
  { paper-count: uint }
)

;; Read-only functions

;; Get paper details by ID
(define-read-only (get-paper (paper-id uint))
  (map-get? papers { paper-id: paper-id })
)

;; Get author profile
(define-read-only (get-author-profile (author principal))
  (map-get? authors { author: author })
)

;; Get citation details
(define-read-only (get-citation (citation-id uint))
  (map-get? citations { citation-id: citation-id })
)

;; Check if a citation exists between two papers
(define-read-only (citation-exists (citing-id uint) (cited-id uint))
  (default-to false (get exists (map-get? paper-citations { citing-id: citing-id, cited-id: cited-id })))
)

;; Check if user can access a paper
(define-read-only (can-access-paper (paper-id uint) (reader principal))
  (match (get-paper paper-id)
    paper
      (if (or 
            (is-eq (get access-level paper) u0)
            (is-eq (get author paper) reader)
            (default-to false (get can-access (map-get? paper-access { paper-id: paper-id, reader: reader }))))
        (ok true)
        (ok false)
      )
    (err err-not-found)
  )
)

;; Get total papers count
(define-read-only (get-total-papers)
  (ok (var-get paper-counter))
)

;; Get total citations count
(define-read-only (get-total-citations)
  (ok (var-get citation-counter))
)

;; Get registration fee
(define-read-only (get-registration-fee)
  (ok (var-get registration-fee))
)

;; Check if contract is paused
(define-read-only (is-paused)
  (ok (var-get contract-paused))
)

;; Get paper version info
(define-read-only (get-paper-version-info (original-id uint))
  (map-get? paper-versions { original-id: original-id })
)

;; Get category statistics
(define-read-only (get-category-stats (category (string-ascii 50)))
  (map-get? category-stats { category: category })
)

;; Public functions

;; Register a new research paper
(define-public (register-paper
    (title-hash (buff 32))
    (abstract-hash (buff 32))
    (content-hash (string-ascii 64))
    (co-authors (list 10 principal))
    (access-level uint)
    (category (string-ascii 50))
    (keywords (list 10 (string-ascii 30)))
  )
  (let
    (
      (new-paper-id (+ (var-get paper-counter) u1))
      (current-block stacks-block-height)
    )
    ;; Check if contract is paused
    (asserts! (not (var-get contract-paused)) err-paused)
    
    ;; Validate inputs
    (asserts! (> (len content-hash) u0) err-invalid-input)
    (asserts! (<= access-level u2) err-invalid-input)
    
    ;; Store paper details
    (map-set papers
      { paper-id: new-paper-id }
      {
        title-hash: title-hash,
        abstract-hash: abstract-hash,
        content-hash: content-hash,
        author: tx-sender,
        co-authors: co-authors,
        publication-timestamp: stacks-block-height,
        registration-block: current-block,
        version: u1,
        previous-version-id: none,
        peer-review-status: u0,
        citation-count: u0,
        access-level: access-level,
        category: category,
        keywords: keywords,
        is-active: true
      }
    )
    
    ;; Initialize version tracking
    (map-set paper-versions
      { original-id: new-paper-id }
      { latest-version-id: new-paper-id, version-count: u1 }
    )
    
    ;; Update or create author profile
    (match (get-author-profile tx-sender)
      author-data
        (map-set authors
          { author: tx-sender }
          (merge author-data { total-papers: (+ (get total-papers author-data) u1) })
        )
      (map-set authors
        { author: tx-sender }
        {
          total-papers: u1,
          total-citations: u0,
          first-publication-block: current-block,
          reputation-score: u0,
          is-verified: false
        }
      )
    )
    
    ;; Update category statistics
    (match (get-category-stats category)
      stats
        (map-set category-stats
          { category: category }
          { paper-count: (+ (get paper-count stats) u1) }
        )
      (map-set category-stats
        { category: category }
        { paper-count: u1 }
      )
    )
    
    ;; Increment counter
    (var-set paper-counter new-paper-id)
    
    (ok new-paper-id)
  )
)

;; Register a new version of an existing paper
(define-public (register-paper-version
    (original-paper-id uint)
    (title-hash (buff 32))
    (abstract-hash (buff 32))
    (content-hash (string-ascii 64))
    (co-authors (list 10 principal))
  )
  (let
    (
      (original-paper (unwrap! (get-paper original-paper-id) err-not-found))
      (new-paper-id (+ (var-get paper-counter) u1))
      (version-info (unwrap! (get-paper-version-info original-paper-id) err-not-found))
      (new-version (+ (get version-count version-info) u1))
    )
    ;; Check authorization
    (asserts! (is-eq (get author original-paper) tx-sender) err-unauthorized)
    (asserts! (not (var-get contract-paused)) err-paused)
    
    ;; Create new version
    (map-set papers
      { paper-id: new-paper-id }
      (merge original-paper {
        title-hash: title-hash,
        abstract-hash: abstract-hash,
        content-hash: content-hash,
        co-authors: co-authors,
        publication-timestamp: stacks-block-height,
        registration-block: stacks-block-height,
        version: new-version,
        previous-version-id: (some original-paper-id),
        citation-count: u0
      })
    )
    
    ;; Update version tracking
    (map-set paper-versions
      { original-id: original-paper-id }
      { latest-version-id: new-paper-id, version-count: new-version }
    )
    
    ;; Increment counter
    (var-set paper-counter new-paper-id)
    
    (ok new-paper-id)
  )
)

;; Add a citation between papers
(define-public (add-citation (citing-paper-id uint) (cited-paper-id uint))
  (let
    (
      (citing-paper (unwrap! (get-paper citing-paper-id) err-not-found))
      (cited-paper (unwrap! (get-paper cited-paper-id) err-not-found))
      (new-citation-id (+ (var-get citation-counter) u1))
    )
    ;; Validate
    (asserts! (not (var-get contract-paused)) err-paused)
    (asserts! (is-eq (get author citing-paper) tx-sender) err-unauthorized)
    (asserts! (not (is-eq citing-paper-id cited-paper-id)) err-invalid-citation)
    (asserts! (not (citation-exists citing-paper-id cited-paper-id)) err-already-exists)
    
    ;; Record citation
    (map-set citations
      { citation-id: new-citation-id }
      {
        citing-paper-id: citing-paper-id,
        cited-paper-id: cited-paper-id,
        citation-timestamp: stacks-block-height,
        citation-block: stacks-block-height
      }
    )
    
    ;; Mark citation relationship
    (map-set paper-citations
      { citing-id: citing-paper-id, cited-id: cited-paper-id }
      { exists: true }
    )
    
    ;; Update citation count on cited paper
    (map-set papers
      { paper-id: cited-paper-id }
      (merge cited-paper { citation-count: (+ (get citation-count cited-paper) u1) })
    )
    
    ;; Update cited author's statistics
    (match (get-author-profile (get author cited-paper))
      author-data
        (map-set authors
          { author: (get author cited-paper) }
          (merge author-data { 
            total-citations: (+ (get total-citations author-data) u1),
            reputation-score: (+ (get reputation-score author-data) u10)
          })
        )
      false
    )
    
    ;; Increment counter
    (var-set citation-counter new-citation-id)
    
    (ok new-citation-id)
  )
)

;; Update peer review status (only author or verified reviewers)
(define-public (update-peer-review-status (paper-id uint) (status uint))
  (let
    (
      (paper (unwrap! (get-paper paper-id) err-not-found))
    )
    (asserts! (not (var-get contract-paused)) err-paused)
    (asserts! (is-eq (get author paper) tx-sender) err-unauthorized)
    (asserts! (<= status u3) err-invalid-input)
    
    (map-set papers
      { paper-id: paper-id }
      (merge paper { peer-review-status: status })
    )
    
    (ok true)
  )
)

;; Grant access to a restricted paper
(define-public (grant-paper-access (paper-id uint) (reader principal))
  (let
    (
      (paper (unwrap! (get-paper paper-id) err-not-found))
    )
    (asserts! (not (var-get contract-paused)) err-paused)
    (asserts! (is-eq (get author paper) tx-sender) err-unauthorized)
    
    (map-set paper-access
      { paper-id: paper-id, reader: reader }
      { can-access: true }
    )
    
    (ok true)
  )
)

;; Revoke access to a restricted paper
(define-public (revoke-paper-access (paper-id uint) (reader principal))
  (let
    (
      (paper (unwrap! (get-paper paper-id) err-not-found))
    )
    (asserts! (not (var-get contract-paused)) err-paused)
    (asserts! (is-eq (get author paper) tx-sender) err-unauthorized)
    
    (map-set paper-access
      { paper-id: paper-id, reader: reader }
      { can-access: false }
    )
    
    (ok true)
  )
)

;; Admin functions

;; Pause contract (emergency use)
(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused true)
    (ok true)
  )
)

;; Unpause contract
(define-public (unpause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused false)
    (ok true)
  )
)

;; Update registration fee
(define-public (set-registration-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set registration-fee new-fee)
    (ok true)
  )
)

;; Verify author (for reputation system)
(define-public (verify-author (author principal))
  (let
    (
      (author-data (unwrap! (get-author-profile author) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set authors
      { author: author }
      (merge author-data { is-verified: true })
    )
    
    (ok true)
  )
)

;; title: pubchain-registry
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

