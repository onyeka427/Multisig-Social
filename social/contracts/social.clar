;; Multisig Social - Bitcoin Social Wallet on Stacks
;; A social wallet with multisig capabilities, social recovery, and group payments

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-wallet-exists (err u102))
(define-constant err-wallet-not-found (err u103))
(define-constant err-invalid-threshold (err u104))
(define-constant err-insufficient-signers (err u105))
(define-constant err-already-signed (err u106))
(define-constant err-transaction-not-found (err u107))
(define-constant err-transaction-executed (err u108))
(define-constant err-threshold-not-met (err u109))
(define-constant err-invalid-amount (err u110))
(define-constant err-guardian-exists (err u111))
(define-constant err-not-guardian (err u112))
(define-constant err-recovery-not-initiated (err u113))
(define-constant err-recovery-period-active (err u114))

;; Data Variables
(define-data-var wallet-nonce uint u0)
(define-data-var transaction-nonce uint u0)

;; Data Maps
;; Social Wallet Structure
(define-map wallets
    { wallet-id: uint }
    {
        owner: principal,
        name: (string-ascii 50),
        threshold: uint,
        signers: (list 10 principal),
        created-at: uint
    }
)

;; Wallet Members/Signers
(define-map wallet-members
    { wallet-id: uint, member: principal }
    { is-signer: bool, joined-at: uint }
)

;; Multisig Transactions
(define-map transactions
    { tx-id: uint }
    {
        wallet-id: uint,
        recipient: principal,
        amount: uint,
        memo: (string-utf8 256),
        created-by: principal,
        created-at: uint,
        executed: bool,
        signatures: (list 10 principal)
    }
)

;; Social Recovery Guardians
(define-map guardians
    { wallet-id: uint, guardian: principal }
    { approved: bool, added-at: uint }
)

;; Recovery Requests
(define-map recovery-requests
    { wallet-id: uint }
    {
        new-owner: principal,
        initiated-at: uint,
        approvals: (list 10 principal),
        executed: bool
    }
)

;; Group Payment Splits
(define-map payment-splits
    { split-id: uint }
    {
        wallet-id: uint,
        total-amount: uint,
        participants: (list 20 { addr: principal, amount: uint }),
        paid-by: principal,
        memo: (string-utf8 256),
        created-at: uint
    }
)

;; Read-only functions
(define-read-only (get-wallet (wallet-id uint))
    (map-get? wallets { wallet-id: wallet-id })
)

(define-read-only (get-transaction (tx-id uint))
    (map-get? transactions { tx-id: tx-id })
)

(define-read-only (is-wallet-member (wallet-id uint) (member principal))
    (default-to false 
        (get is-signer (map-get? wallet-members { wallet-id: wallet-id, member: member }))
    )
)

(define-read-only (get-recovery-request (wallet-id uint))
    (map-get? recovery-requests { wallet-id: wallet-id })
)

(define-read-only (is-guardian (wallet-id uint) (guardian principal))
    (default-to false
        (get approved (map-get? guardians { wallet-id: wallet-id, guardian: guardian }))
    )
)

;; Private functions
(define-private (is-valid-threshold (threshold uint) (signer-count uint))
    (and (> threshold u0) (<= threshold signer-count))
)

;; Public functions

;; Create a new social wallet
(define-public (create-wallet (name (string-ascii 50)) (signers (list 10 principal)) (threshold uint))
    (let
        (
            (wallet-id (var-get wallet-nonce))
            (signer-count (len signers))
        )
        ;; Validate inputs
        (asserts! (is-valid-threshold threshold signer-count) err-invalid-threshold)
        (asserts! (is-none (map-get? wallets { wallet-id: wallet-id })) err-wallet-exists)
        
        ;; Create wallet
        (map-set wallets
            { wallet-id: wallet-id }
            {
                owner: tx-sender,
                name: name,
                threshold: threshold,
                signers: signers,
                created-at: block-height
            }
        )
        
        ;; Add wallet members
        (map add-wallet-member signers)
        
        ;; Increment nonce
        (var-set wallet-nonce (+ wallet-id u1))
        
        (ok wallet-id)
    )
)

;; Helper function to add wallet members
(define-private (add-wallet-member (member principal))
    (let ((wallet-id (var-get wallet-nonce)))
        (map-set wallet-members
            { wallet-id: wallet-id, member: member }
            { is-signer: true, joined-at: block-height }
        )
        true
    )
)

;; Propose a transaction
(define-public (propose-transaction 
    (wallet-id uint) 
    (recipient principal) 
    (amount uint) 
    (memo (string-utf8 256)))
    (let
        (
            (tx-id (var-get transaction-nonce))
            (wallet (unwrap! (get-wallet wallet-id) err-wallet-not-found))
        )
        ;; Verify sender is a wallet member
        (asserts! (is-wallet-member wallet-id tx-sender) err-not-authorized)
        (asserts! (> amount u0) err-invalid-amount)
        
        ;; Create transaction
        (map-set transactions
            { tx-id: tx-id }
            {
                wallet-id: wallet-id,
                recipient: recipient,
                amount: amount,
                memo: memo,
                created-by: tx-sender,
                created-at: block-height,
                executed: false,
                signatures: (list tx-sender)
            }
        )
        
        ;; Increment nonce
        (var-set transaction-nonce (+ tx-id u1))
        
        (ok tx-id)
    )
)

;; Sign a transaction
(define-public (sign-transaction (tx-id uint))
    (let
        (
            (transaction (unwrap! (get-transaction tx-id) err-transaction-not-found))
            (wallet-id (get wallet-id transaction))
            (signatures (get signatures transaction))
        )
        ;; Verify sender is a wallet member
        (asserts! (is-wallet-member wallet-id tx-sender) err-not-authorized)
        
        ;; Check transaction not executed
        (asserts! (not (get executed transaction)) err-transaction-executed)
        
        ;; Check not already signed
        (asserts! (is-none (index-of signatures tx-sender)) err-already-signed)
        
        ;; Add signature
        (map-set transactions
            { tx-id: tx-id }
            (merge transaction { signatures: (unwrap-panic (as-max-len? (append signatures tx-sender) u10)) })
        )
        
        (ok true)
    )
)

;; Execute a transaction (once threshold is met)
(define-public (execute-transaction (tx-id uint))
    (let
        (
            (transaction (unwrap! (get-transaction tx-id) err-transaction-not-found))
            (wallet-id (get wallet-id transaction))
            (wallet (unwrap! (get-wallet wallet-id) err-wallet-not-found))
            (signature-count (len (get signatures transaction)))
            (threshold (get threshold wallet))
        )
        ;; Check transaction not executed
        (asserts! (not (get executed transaction)) err-transaction-executed)
        
        ;; Check threshold met
        (asserts! (>= signature-count threshold) err-threshold-not-met)
        
        ;; Mark as executed
        (map-set transactions
            { tx-id: tx-id }
            (merge transaction { executed: true })
        )
        
        ;; Transfer STX
        (try! (stx-transfer? (get amount transaction) tx-sender (get recipient transaction)))
        
        (ok true)
    )
)

;; Add a guardian for social recovery
(define-public (add-guardian (wallet-id uint) (guardian principal))
    (let
        (
            (wallet (unwrap! (get-wallet wallet-id) err-wallet-not-found))
        )
        ;; Only wallet owner can add guardians
        (asserts! (is-eq tx-sender (get owner wallet)) err-not-authorized)
        
        ;; Check guardian doesn't exist
        (asserts! (is-none (map-get? guardians { wallet-id: wallet-id, guardian: guardian })) 
            err-guardian-exists)
        
        ;; Add guardian
        (map-set guardians
            { wallet-id: wallet-id, guardian: guardian }
            { approved: true, added-at: block-height }
        )
        
        (ok true)
    )
)

;; Initiate social recovery
(define-public (initiate-recovery (wallet-id uint) (new-owner principal))
    (let
        (
            (wallet (unwrap! (get-wallet wallet-id) err-wallet-not-found))
        )
        ;; Only guardians can initiate recovery
        (asserts! (is-guardian wallet-id tx-sender) err-not-guardian)
        
        ;; Create recovery request
        (map-set recovery-requests
            { wallet-id: wallet-id }
            {
                new-owner: new-owner,
                initiated-at: block-height,
                approvals: (list tx-sender),
                executed: false
            }
        )
        
        (ok true)
    )
)

;; Approve recovery (by other guardians)
(define-public (approve-recovery (wallet-id uint))
    (let
        (
            (recovery (unwrap! (get-recovery-request wallet-id) err-recovery-not-initiated))
            (approvals (get approvals recovery))
        )
        ;; Only guardians can approve
        (asserts! (is-guardian wallet-id tx-sender) err-not-guardian)
        
        ;; Check not already approved
        (asserts! (is-none (index-of approvals tx-sender)) err-already-signed)
        
        ;; Add approval
        (map-set recovery-requests
            { wallet-id: wallet-id }
            (merge recovery { approvals: (unwrap-panic (as-max-len? (append approvals tx-sender) u10)) })
        )
        
        (ok true)
    )
)

;; Execute recovery (requires majority of guardians)
(define-public (execute-recovery (wallet-id uint))
    (let
        (
            (wallet (unwrap! (get-wallet wallet-id) err-wallet-not-found))
            (recovery (unwrap! (get-recovery-request wallet-id) err-recovery-not-initiated))
            (approval-count (len (get approvals recovery)))
        )
        ;; Check not already executed
        (asserts! (not (get executed recovery)) err-transaction-executed)
        
        ;; Require at least 2 guardian approvals (simple majority logic)
        (asserts! (>= approval-count u2) err-threshold-not-met)
        
        ;; Update wallet owner
        (map-set wallets
            { wallet-id: wallet-id }
            (merge wallet { owner: (get new-owner recovery) })
        )
        
        ;; Mark recovery as executed
        (map-set recovery-requests
            { wallet-id: wallet-id }
            (merge recovery { executed: true })
        )
        
        (ok true)
    )
)

;; Create a payment split
(define-public (create-payment-split
    (wallet-id uint)
    (total-amount uint)
    (participants (list 20 { addr: principal, amount: uint }))
    (memo (string-utf8 256)))
    (let
        (
            (split-id (var-get transaction-nonce))
        )
        ;; Verify sender is a wallet member
        (asserts! (is-wallet-member wallet-id tx-sender) err-not-authorized)
        (asserts! (> total-amount u0) err-invalid-amount)
        
        ;; Create split
        (map-set payment-splits
            { split-id: split-id }
            {
                wallet-id: wallet-id,
                total-amount: total-amount,
                participants: participants,
                paid-by: tx-sender,
                memo: memo,
                created-at: block-height
            }
        )
        
        (ok split-id)
    )
)