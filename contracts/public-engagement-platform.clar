;; Government Communications Consulting Platform
;; Manages message development, community outreach, feedback collection, and crisis communication

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INITIATIVE-NOT-FOUND (err u101))
(define-constant ERR-MESSAGE-NOT-FOUND (err u102))
(define-constant ERR-FEEDBACK-NOT-FOUND (err u103))

;; Data variables
(define-data-var initiative-counter uint u0)

;; Data maps
(define-map initiatives
    uint
    {
        title: (string-ascii 200),
        agency: principal,
        consultant: principal,
        initiative-type: (string-ascii 50),
        status: (string-ascii 20),
        start-date: uint,
        message-count: uint,
        feedback-count: uint
    }
)

(define-map messages
    {initiative-id: uint, message-id: uint}
    {
        message-type: (string-ascii 50),
        content-hash: (string-ascii 64),
        target-audience: (string-ascii 100),
        distribution-date: uint,
        status: (string-ascii 20)
    }
)

(define-map feedback-items
    {initiative-id: uint, feedback-id: uint}
    {
        source: (string-ascii 100),
        sentiment: (string-ascii 20),
        content-summary: (string-ascii 300),
        received-date: uint,
        addressed: bool
    }
)

(define-map initiative-message-counter uint uint)
(define-map initiative-feedback-counter uint uint)

;; Public functions
(define-public (create-initiative (title (string-ascii 200)) (agency principal) (consultant principal) (initiative-type (string-ascii 50)) (start-date uint))
    (let
        (
            (initiative-id (+ (var-get initiative-counter) u1))
        )
        (map-set initiatives initiative-id {
            title: title,
            agency: agency,
            consultant: consultant,
            initiative-type: initiative-type,
            status: "planning",
            start-date: start-date,
            message-count: u0,
            feedback-count: u0
        })
        (var-set initiative-counter initiative-id)
        (map-set initiative-message-counter initiative-id u0)
        (map-set initiative-feedback-counter initiative-id u0)
        (ok initiative-id)
    )
)

(define-public (add-message (initiative-id uint) (message-type (string-ascii 50)) (content-hash (string-ascii 64)) (target-audience (string-ascii 100)))
    (let
        (
            (initiative (unwrap! (map-get? initiatives initiative-id) ERR-INITIATIVE-NOT-FOUND))
            (message-counter (default-to u0 (map-get? initiative-message-counter initiative-id)))
            (new-message-id (+ message-counter u1))
        )
        (asserts! (is-eq tx-sender (get consultant initiative)) ERR-NOT-AUTHORIZED)
        
        (map-set messages {initiative-id: initiative-id, message-id: new-message-id} {
            message-type: message-type,
            content-hash: content-hash,
            target-audience: target-audience,
            distribution-date: stacks-block-height,
            status: "draft"
        })
        
        (map-set initiative-message-counter initiative-id new-message-id)
        (map-set initiatives initiative-id (merge initiative {message-count: new-message-id}))
        (ok new-message-id)
    )
)

(define-public (publish-message (initiative-id uint) (message-id uint))
    (let
        (
            (initiative (unwrap! (map-get? initiatives initiative-id) ERR-INITIATIVE-NOT-FOUND))
            (message (unwrap! (map-get? messages {initiative-id: initiative-id, message-id: message-id}) ERR-MESSAGE-NOT-FOUND))
        )
        (asserts! (is-eq tx-sender (get consultant initiative)) ERR-NOT-AUTHORIZED)
        
        (map-set messages {initiative-id: initiative-id, message-id: message-id}
            (merge message {status: "published"}))
        (ok true)
    )
)

(define-public (add-feedback (initiative-id uint) (source (string-ascii 100)) (sentiment (string-ascii 20)) (content-summary (string-ascii 300)))
    (let
        (
            (initiative (unwrap! (map-get? initiatives initiative-id) ERR-INITIATIVE-NOT-FOUND))
            (feedback-counter (default-to u0 (map-get? initiative-feedback-counter initiative-id)))
            (new-feedback-id (+ feedback-counter u1))
        )
        (asserts! (is-eq tx-sender (get consultant initiative)) ERR-NOT-AUTHORIZED)
        
        (map-set feedback-items {initiative-id: initiative-id, feedback-id: new-feedback-id} {
            source: source,
            sentiment: sentiment,
            content-summary: content-summary,
            received-date: stacks-block-height,
            addressed: false
        })
        
        (map-set initiative-feedback-counter initiative-id new-feedback-id)
        (map-set initiatives initiative-id (merge initiative {feedback-count: new-feedback-id}))
        (ok new-feedback-id)
    )
)

(define-public (mark-feedback-addressed (initiative-id uint) (feedback-id uint))
    (let
        (
            (initiative (unwrap! (map-get? initiatives initiative-id) ERR-INITIATIVE-NOT-FOUND))
            (feedback (unwrap! (map-get? feedback-items {initiative-id: initiative-id, feedback-id: feedback-id}) ERR-FEEDBACK-NOT-FOUND))
        )
        (asserts! (is-eq tx-sender (get consultant initiative)) ERR-NOT-AUTHORIZED)
        
        (map-set feedback-items {initiative-id: initiative-id, feedback-id: feedback-id}
            (merge feedback {addressed: true}))
        (ok true)
    )
)

(define-public (activate-crisis-mode (initiative-id uint))
    (let
        (
            (initiative (unwrap! (map-get? initiatives initiative-id) ERR-INITIATIVE-NOT-FOUND))
        )
        (asserts! (is-eq tx-sender (get consultant initiative)) ERR-NOT-AUTHORIZED)
        
        (map-set initiatives initiative-id (merge initiative {status: "crisis"}))
        (ok true)
    )
)

;; Read-only functions
(define-read-only (get-initiative (initiative-id uint))
    (map-get? initiatives initiative-id)
)

(define-read-only (get-message (initiative-id uint) (message-id uint))
    (map-get? messages {initiative-id: initiative-id, message-id: message-id})
)

(define-read-only (get-feedback (initiative-id uint) (feedback-id uint))
    (map-get? feedback-items {initiative-id: initiative-id, feedback-id: feedback-id})
)

(define-read-only (get-initiative-count)
    (var-get initiative-counter)
)

