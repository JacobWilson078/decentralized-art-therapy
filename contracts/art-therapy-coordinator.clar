;; Art Therapy Coordinator Contract
;; Manages art therapist credentials, client matching, session coordination, and therapeutic progress tracking

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-not-verified (err u105))

;; Data Variables
(define-data-var therapist-nonce uint u0)
(define-data-var session-nonce uint u0)
(define-data-var resource-nonce uint u0)
(define-data-var total-sessions uint u0)
(define-data-var total-therapists uint u0)

;; Specializations: 1=trauma, 2=anxiety, 3=depression, 4=child-therapy, 5=group-therapy, 6=grief
;; Session Status: 1=scheduled, 2=completed, 3=cancelled
;; Progress Levels: 1=beginning, 2=developing, 3=progressing, 4=achieved

;; Data Maps

;; Art therapists with credentials
(define-map art-therapists
    principal
    {
        name: (string-ascii 100),
        credentials: (string-ascii 200),
        specializations: (list 10 uint),
        license-number: (string-ascii 50),
        license-expiry: uint,
        verified: bool,
        total-sessions: uint,
        rating-sum: uint,
        rating-count: uint,
        available: bool
    }
)

;; Client profiles
(define-map clients
    principal
    {
        needs: (list 5 uint),
        matched-therapist: (optional principal),
        active-sessions: uint,
        total-sessions-completed: uint,
        joined-at: uint
    }
)

;; Therapy sessions
(define-map therapy-sessions
    uint
    {
        therapist: principal,
        client: principal,
        session-type: uint,
        scheduled-date: uint,
        status: uint,
        session-notes-hash: (optional (buff 32)),
        completed-at: uint
    }
)

;; Client progress tracking
(define-map client-progress
    { client: principal, therapist: principal }
    {
        goals: (string-ascii 300),
        progress-level: uint,
        sessions-count: uint,
        art-pieces-created: uint,
        last-updated: uint
    }
)

;; Art portfolio entries
(define-map art-portfolio
    { client: principal, entry-id: uint }
    {
        title: (string-ascii 100),
        medium: (string-ascii 50),
        creation-date: uint,
        therapist: principal,
        reflection-notes-hash: (buff 32)
    }
)

;; Therapeutic resources
(define-map therapy-resources
    uint
    {
        title: (string-ascii 100),
        resource-type: (string-ascii 50),
        specialization: uint,
        content-hash: (buff 32),
        author: principal,
        created-at: uint,
        helpful-count: uint
    }
)

;; Session feedback
(define-map session-feedback
    uint
    {
        session-id: uint,
        rating: uint,
        feedback-hash: (buff 32),
        submitted-at: uint
    }
)

;; Therapist availability
(define-map therapist-availability
    { therapist: principal, date: uint }
    {
        available-slots: uint,
        booked-slots: uint
    }
)

;; Read-only functions

(define-read-only (get-therapist (therapist principal))
    (map-get? art-therapists therapist)
)

(define-read-only (get-client (client principal))
    (map-get? clients client)
)

(define-read-only (get-session (session-id uint))
    (map-get? therapy-sessions session-id)
)

(define-read-only (get-client-progress (client principal) (therapist principal))
    (map-get? client-progress { client: client, therapist: therapist })
)

(define-read-only (get-portfolio-entry (client principal) (entry-id uint))
    (map-get? art-portfolio { client: client, entry-id: entry-id })
)

(define-read-only (get-resource (resource-id uint))
    (map-get? therapy-resources resource-id)
)

(define-read-only (get-session-feedback (session-id uint))
    (map-get? session-feedback session-id)
)

(define-read-only (get-total-sessions)
    (ok (var-get total-sessions))
)

(define-read-only (get-total-therapists)
    (ok (var-get total-therapists))
)

(define-read-only (is-therapist-available (therapist principal) (date uint))
    (match (map-get? therapist-availability { therapist: therapist, date: date })
        avail (ok (< (get booked-slots avail) (get available-slots avail)))
        (ok false)
    )
)

;; Public functions

;; Register art therapist
(define-public (register-therapist
    (name (string-ascii 100))
    (credentials (string-ascii 200))
    (specializations (list 10 uint))
    (license-number (string-ascii 50))
    (license-expiry uint)
)
    (begin
        (asserts! (is-none (map-get? art-therapists tx-sender)) err-already-exists)
        
        (map-set art-therapists tx-sender {
            name: name,
            credentials: credentials,
            specializations: specializations,
            license-number: license-number,
            license-expiry: license-expiry,
            verified: false,
            total-sessions: u0,
            rating-sum: u0,
            rating-count: u0,
            available: true
        })
        
        (var-set total-therapists (+ (var-get total-therapists) u1))
        (ok true)
    )
)

;; Verify therapist (owner only)
(define-public (verify-therapist (therapist principal))
    (let
        (
            (therapist-data (unwrap! (map-get? art-therapists therapist) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
        
        (ok (map-set art-therapists therapist (merge therapist-data { verified: true })))
    )
)

;; Register client
(define-public (register-client (needs (list 5 uint)))
    (begin
        (asserts! (is-none (map-get? clients tx-sender)) err-already-exists)
        
        (ok (map-set clients tx-sender {
            needs: needs,
            matched-therapist: none,
            active-sessions: u0,
            total-sessions-completed: u0,
            joined-at: stacks-block-height
        }))
    )
)

;; Match client with therapist
(define-public (match-with-therapist (therapist principal))
    (let
        (
            (client-data (unwrap! (map-get? clients tx-sender) err-not-found))
            (therapist-data (unwrap! (map-get? art-therapists therapist) err-not-found))
        )
        (asserts! (get verified therapist-data) err-not-verified)
        (asserts! (get available therapist-data) err-unauthorized)
        (asserts! (> (get license-expiry therapist-data) stacks-block-height) err-not-verified)
        
        (ok (map-set clients tx-sender (merge client-data { matched-therapist: (some therapist) })))
    )
)

;; Set therapist availability
(define-public (set-availability (date uint) (slots uint))
    (let
        (
            (therapist-data (unwrap! (map-get? art-therapists tx-sender) err-not-found))
        )
        (asserts! (get verified therapist-data) err-not-verified)
        
        (ok (map-set therapist-availability { therapist: tx-sender, date: date } {
            available-slots: slots,
            booked-slots: u0
        }))
    )
)

;; Schedule therapy session
(define-public (schedule-session (therapist principal) (session-type uint) (scheduled-date uint))
    (let
        (
            (session-id (+ (var-get session-nonce) u1))
            (client-data (unwrap! (map-get? clients tx-sender) err-not-found))
            (therapist-data (unwrap! (map-get? art-therapists therapist) err-not-found))
            (availability (unwrap! (map-get? therapist-availability { therapist: therapist, date: scheduled-date }) err-not-found))
        )
        (asserts! (get verified therapist-data) err-not-verified)
        (asserts! (< (get booked-slots availability) (get available-slots availability)) (err u106))
        
        ;; Create session
        (map-set therapy-sessions session-id {
            therapist: therapist,
            client: tx-sender,
            session-type: session-type,
            scheduled-date: scheduled-date,
            status: u1,
            session-notes-hash: none,
            completed-at: u0
        })
        
        ;; Update availability
        (map-set therapist-availability { therapist: therapist, date: scheduled-date } (merge availability {
            booked-slots: (+ (get booked-slots availability) u1)
        }))
        
        ;; Update client
        (map-set clients tx-sender (merge client-data {
            active-sessions: (+ (get active-sessions client-data) u1)
        }))
        
        (var-set session-nonce session-id)
        (ok session-id)
    )
)

;; Complete therapy session
(define-public (complete-session (session-id uint) (notes-hash (buff 32)))
    (let
        (
            (session (unwrap! (map-get? therapy-sessions session-id) err-not-found))
            (therapist-data (unwrap! (map-get? art-therapists tx-sender) err-not-found))
            (client-data (unwrap! (map-get? clients (get client session)) err-not-found))
        )
        (asserts! (is-eq tx-sender (get therapist session)) err-unauthorized)
        (asserts! (is-eq (get status session) u1) err-invalid-status)
        
        ;; Update session
        (map-set therapy-sessions session-id (merge session {
            status: u2,
            session-notes-hash: (some notes-hash),
            completed-at: stacks-block-height
        }))
        
        ;; Update therapist stats
        (map-set art-therapists tx-sender (merge therapist-data {
            total-sessions: (+ (get total-sessions therapist-data) u1)
        }))
        
        ;; Update client
        (map-set clients (get client session) (merge client-data {
            active-sessions: (- (get active-sessions client-data) u1),
            total-sessions-completed: (+ (get total-sessions-completed client-data) u1)
        }))
        
        (var-set total-sessions (+ (var-get total-sessions) u1))
        (ok true)
    )
)

;; Update client progress
(define-public (update-progress
    (client principal)
    (goals (string-ascii 300))
    (progress-level uint)
    (art-pieces uint)
)
    (let
        (
            (therapist-data (unwrap! (map-get? art-therapists tx-sender) err-not-found))
            (client-data (unwrap! (map-get? clients client) err-not-found))
            (current-progress (default-to
                { goals: "", progress-level: u1, sessions-count: u0, art-pieces-created: u0, last-updated: u0 }
                (map-get? client-progress { client: client, therapist: tx-sender })
            ))
        )
        (asserts! (is-eq (some tx-sender) (get matched-therapist client-data)) err-unauthorized)
        
        (ok (map-set client-progress { client: client, therapist: tx-sender } {
            goals: goals,
            progress-level: progress-level,
            sessions-count: (+ (get sessions-count current-progress) u1),
            art-pieces-created: art-pieces,
            last-updated: stacks-block-height
        }))
    )
)

;; Add art portfolio entry
(define-public (add-portfolio-entry
    (entry-id uint)
    (title (string-ascii 100))
    (medium (string-ascii 50))
    (reflection-hash (buff 32))
)
    (let
        (
            (client-data (unwrap! (map-get? clients tx-sender) err-not-found))
            (therapist (unwrap! (get matched-therapist client-data) err-not-found))
        )
        (ok (map-set art-portfolio { client: tx-sender, entry-id: entry-id } {
            title: title,
            medium: medium,
            creation-date: stacks-block-height,
            therapist: therapist,
            reflection-notes-hash: reflection-hash
        }))
    )
)

;; Submit session feedback
(define-public (submit-feedback (session-id uint) (rating uint) (feedback-hash (buff 32)))
    (let
        (
            (session (unwrap! (map-get? therapy-sessions session-id) err-not-found))
            (therapist-data (unwrap! (map-get? art-therapists (get therapist session)) err-not-found))
        )
        (asserts! (is-eq tx-sender (get client session)) err-unauthorized)
        (asserts! (is-eq (get status session) u2) err-invalid-status)
        (asserts! (and (>= rating u1) (<= rating u5)) (err u107))
        
        ;; Record feedback
        (map-set session-feedback session-id {
            session-id: session-id,
            rating: rating,
            feedback-hash: feedback-hash,
            submitted-at: stacks-block-height
        })
        
        ;; Update therapist rating
        (map-set art-therapists (get therapist session) (merge therapist-data {
            rating-sum: (+ (get rating-sum therapist-data) rating),
            rating-count: (+ (get rating-count therapist-data) u1)
        }))
        
        (ok true)
    )
)

;; Add therapeutic resource
(define-public (add-resource
    (title (string-ascii 100))
    (resource-type (string-ascii 50))
    (specialization uint)
    (content-hash (buff 32))
)
    (let
        (
            (resource-id (+ (var-get resource-nonce) u1))
            (therapist-data (unwrap! (map-get? art-therapists tx-sender) err-not-found))
        )
        (asserts! (get verified therapist-data) err-not-verified)
        
        (map-set therapy-resources resource-id {
            title: title,
            resource-type: resource-type,
            specialization: specialization,
            content-hash: content-hash,
            author: tx-sender,
            created-at: stacks-block-height,
            helpful-count: u0
        })
        
        (var-set resource-nonce resource-id)
        (ok resource-id)
    )
)

;; Mark resource as helpful
(define-public (mark-resource-helpful (resource-id uint))
    (let
        (
            (resource (unwrap! (map-get? therapy-resources resource-id) err-not-found))
        )
        (ok (map-set therapy-resources resource-id (merge resource {
            helpful-count: (+ (get helpful-count resource) u1)
        })))
    )
)

;; Cancel session
(define-public (cancel-session (session-id uint))
    (let
        (
            (session (unwrap! (map-get? therapy-sessions session-id) err-not-found))
            (client-data (unwrap! (map-get? clients (get client session)) err-not-found))
        )
        (asserts! (or
            (is-eq tx-sender (get client session))
            (is-eq tx-sender (get therapist session))
        ) err-unauthorized)
        (asserts! (is-eq (get status session) u1) err-invalid-status)
        
        ;; Update session
        (map-set therapy-sessions session-id (merge session { status: u3 }))
        
        ;; Update client
        (map-set clients (get client session) (merge client-data {
            active-sessions: (- (get active-sessions client-data) u1)
        }))
        
        (ok true)
    )
)

;; Update therapist availability status
(define-public (update-therapist-availability (available bool))
    (let
        (
            (therapist-data (unwrap! (map-get? art-therapists tx-sender) err-not-found))
        )
        (ok (map-set art-therapists tx-sender (merge therapist-data { available: available })))
    )
)

