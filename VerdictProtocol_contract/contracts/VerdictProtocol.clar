;; title: VerdictProtocol
;; version: 1.0.0
;; summary: Adjudication infrastructure for transparent panel assembly and legal proceedings
;; description: Contract enabling transparent panel assembly, determination recording,
;;              and immutable legal proceeding documentation on-chain

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-panel-not-complete (err u105))
(define-constant err-invalid-panelist (err u106))
(define-constant err-already-voted (err u107))
(define-constant err-case-closed (err u108))

;; Case status constants
(define-constant STATUS-PENDING u1)
(define-constant STATUS-ACTIVE u2)
(define-constant STATUS-DELIBERATION u3)
(define-constant STATUS-CLOSED u4)

;; data vars
(define-data-var case-nonce uint u0)
(define-data-var panel-nonce uint u0)
(define-data-var min-panel-size uint u3)
(define-data-var max-panel-size uint u9)

;; data maps

;; Cases: store legal case information
(define-map cases
    uint ;; case-id
    {
        title: (string-ascii 256),
        description: (string-utf8 1024),
        initiator: principal,
        panel-id: uint,
        status: uint,
        created-at: uint,
        closed-at: (optional uint),
        verdict: (optional (string-utf8 2048))
    }
)

;; Panels: store adjudication panel information
(define-map panels
    uint ;; panel-id
    {
        case-id: uint,
        size: uint,
        required-votes: uint,
        created-at: uint,
        is-complete: bool
    }
)

;; Panel members: track who is on each panel
(define-map panel-members
    { panel-id: uint, member: principal }
    {
        joined-at: uint,
        is-active: bool
    }
)

;; Votes: record panel member votes
(define-map votes
    { case-id: uint, voter: principal }
    {
        vote-decision: (string-utf8 512),
        reasoning: (string-utf8 2048),
        voted-at: uint
    }
)

;; Case documents: immutable legal proceeding documentation
(define-map case-documents
    { case-id: uint, doc-index: uint }
    {
        document-hash: (buff 32),
        document-type: (string-ascii 64),
        uploader: principal,
        uploaded-at: uint,
        description: (string-utf8 512)
    }
)

;; Track document count per case
(define-map case-document-count
    uint ;; case-id
    uint ;; count
)

;; public functions

;; Create a new legal case
(define-public (create-case (title (string-ascii 256)) (description (string-utf8 1024)))
    (let
        (
            (case-id (+ (var-get case-nonce) u1))
            (panel-id (+ (var-get panel-nonce) u1))
        )
        ;; Create the panel
        (map-set panels panel-id
            {
                case-id: case-id,
                size: u0,
                required-votes: (var-get min-panel-size),
                created-at: stacks-block-height,
                is-complete: false
            }
        )

        ;; Create the case
        (map-set cases case-id
            {
                title: title,
                description: description,
                initiator: tx-sender,
                panel-id: panel-id,
                status: STATUS-PENDING,
                created-at: stacks-block-height,
                closed-at: none,
                verdict: none
            }
        )

        ;; Initialize document count
        (map-set case-document-count case-id u0)

        ;; Update nonces
        (var-set case-nonce case-id)
        (var-set panel-nonce panel-id)

        (ok case-id)
    )
)

;; Add a panelist to a case's adjudication panel
(define-public (add-panelist (case-id uint) (panelist principal))
    (let
        (
            (case-info (unwrap! (map-get? cases case-id) err-not-found))
            (panel-id (get panel-id case-info))
            (panel-info (unwrap! (map-get? panels panel-id) err-not-found))
            (current-size (get size panel-info))
        )
        ;; Only case initiator or contract owner can add panelists
        (asserts! (or (is-eq tx-sender (get initiator case-info))
                     (is-eq tx-sender contract-owner)) err-unauthorized)

        ;; Can only add panelists to pending cases
        (asserts! (is-eq (get status case-info) STATUS-PENDING) err-invalid-status)

        ;; Check panel size limit
        (asserts! (< current-size (var-get max-panel-size)) err-panel-not-complete)

        ;; Check if panelist already exists
        (asserts! (is-none (map-get? panel-members { panel-id: panel-id, member: panelist }))
                 err-already-exists)

        ;; Add panelist to panel
        (map-set panel-members
            { panel-id: panel-id, member: panelist }
            {
                joined-at: stacks-block-height,
                is-active: true
            }
        )

        ;; Update panel size
        (map-set panels panel-id
            (merge panel-info {
                size: (+ current-size u1),
                is-complete: (>= (+ current-size u1) (var-get min-panel-size))
            })
        )

        (ok true)
    )
)

;; Activate a case (move from pending to active)
(define-public (activate-case (case-id uint))
    (let
        (
            (case-info (unwrap! (map-get? cases case-id) err-not-found))
            (panel-id (get panel-id case-info))
            (panel-info (unwrap! (map-get? panels panel-id) err-not-found))
        )
        ;; Only case initiator or contract owner can activate
        (asserts! (or (is-eq tx-sender (get initiator case-info))
                     (is-eq tx-sender contract-owner)) err-unauthorized)

        ;; Must be in pending status
        (asserts! (is-eq (get status case-info) STATUS-PENDING) err-invalid-status)

        ;; Panel must be complete
        (asserts! (get is-complete panel-info) err-panel-not-complete)

        ;; Update case status
        (map-set cases case-id
            (merge case-info { status: STATUS-ACTIVE })
        )

        (ok true)
    )
)

;; Submit a vote/determination on a case
(define-public (submit-vote (case-id uint) (decision (string-utf8 512)) (reasoning (string-utf8 2048)))
    (let
        (
            (case-info (unwrap! (map-get? cases case-id) err-not-found))
            (panel-id (get panel-id case-info))
        )
        ;; Case must be active or in deliberation
        (asserts! (or (is-eq (get status case-info) STATUS-ACTIVE)
                     (is-eq (get status case-info) STATUS-DELIBERATION)) err-invalid-status)

        ;; Voter must be a panel member
        (asserts! (is-some (map-get? panel-members { panel-id: panel-id, member: tx-sender }))
                 err-invalid-panelist)

        ;; Check if already voted
        (asserts! (is-none (map-get? votes { case-id: case-id, voter: tx-sender }))
                 err-already-voted)

        ;; Record vote
        (map-set votes
            { case-id: case-id, voter: tx-sender }
            {
                vote-decision: decision,
                reasoning: reasoning,
                voted-at: stacks-block-height
            }
        )

        ;; Move to deliberation status if still active
        (if (is-eq (get status case-info) STATUS-ACTIVE)
            (map-set cases case-id
                (merge case-info { status: STATUS-DELIBERATION })
            )
            true
        )

        (ok true)
    )
)

;; Close a case with final verdict
(define-public (close-case (case-id uint) (verdict (string-utf8 2048)))
    (let
        (
            (case-info (unwrap! (map-get? cases case-id) err-not-found))
        )
        ;; Only case initiator or contract owner can close
        (asserts! (or (is-eq tx-sender (get initiator case-info))
                     (is-eq tx-sender contract-owner)) err-unauthorized)

        ;; Must be in deliberation status
        (asserts! (is-eq (get status case-info) STATUS-DELIBERATION) err-invalid-status)

        ;; Update case with verdict and close
        (map-set cases case-id
            (merge case-info {
                status: STATUS-CLOSED,
                closed-at: (some stacks-block-height),
                verdict: (some verdict)
            })
        )

        (ok true)
    )
)

;; Upload immutable case document
(define-public (upload-document
    (case-id uint)
    (doc-hash (buff 32))
    (doc-type (string-ascii 64))
    (description (string-utf8 512)))
    (let
        (
            (case-info (unwrap! (map-get? cases case-id) err-not-found))
            (doc-count (default-to u0 (map-get? case-document-count case-id)))
            (panel-id (get panel-id case-info))
        )
        ;; Case must not be closed
        (asserts! (not (is-eq (get status case-info) STATUS-CLOSED)) err-case-closed)

        ;; Only case initiator, panel members, or contract owner can upload
        (asserts! (or (is-eq tx-sender (get initiator case-info))
                     (is-eq tx-sender contract-owner)
                     (is-some (map-get? panel-members { panel-id: panel-id, member: tx-sender })))
                 err-unauthorized)

        ;; Store document
        (map-set case-documents
            { case-id: case-id, doc-index: doc-count }
            {
                document-hash: doc-hash,
                document-type: doc-type,
                uploader: tx-sender,
                uploaded-at: stacks-block-height,
                description: description
            }
        )

        ;; Increment document count
        (map-set case-document-count case-id (+ doc-count u1))

        (ok doc-count)
    )
)

;; read only functions

;; Get case information
(define-read-only (get-case (case-id uint))
    (ok (map-get? cases case-id))
)

;; Get panel information
(define-read-only (get-panel (panel-id uint))
    (ok (map-get? panels panel-id))
)

;; Check if address is panel member
(define-read-only (is-panel-member (panel-id uint) (member principal))
    (ok (is-some (map-get? panel-members { panel-id: panel-id, member: member })))
)

;; Get vote information
(define-read-only (get-vote (case-id uint) (voter principal))
    (ok (map-get? votes { case-id: case-id, voter: voter }))
)

;; Get case document
(define-read-only (get-document (case-id uint) (doc-index uint))
    (ok (map-get? case-documents { case-id: case-id, doc-index: doc-index }))
)

;; Get document count for a case
(define-read-only (get-document-count (case-id uint))
    (ok (default-to u0 (map-get? case-document-count case-id)))
)

;; Get current case nonce
(define-read-only (get-case-nonce)
    (ok (var-get case-nonce))
)

;; Get panel configuration
(define-read-only (get-panel-config)
    (ok {
        min-size: (var-get min-panel-size),
        max-size: (var-get max-panel-size)
    })
)

;; Admin functions (contract owner only)

;; Update minimum panel size
(define-public (set-min-panel-size (new-size uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set min-panel-size new-size)
        (ok true)
    )
)

;; Update maximum panel size
(define-public (set-max-panel-size (new-size uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set max-panel-size new-size)
        (ok true)
    )
)
