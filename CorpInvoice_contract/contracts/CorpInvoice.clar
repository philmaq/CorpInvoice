;; title: CorpInvoice
;; version: 1.0.0
;; summary: Enterprise-grade invoicing solution with multi-signature approvals
;; description: Multi-signature invoice system with compliance tracking and ERP integration hooks

;; ============================================
;; Constants
;; ============================================

;; Error codes
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INVOICE_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_APPROVED (err u102))
(define-constant ERR_ALREADY_REJECTED (err u103))
(define-constant ERR_ALREADY_PAID (err u104))
(define-constant ERR_INSUFFICIENT_APPROVALS (err u105))
(define-constant ERR_INVALID_AMOUNT (err u106))
(define-constant ERR_INVOICE_EXPIRED (err u107))
(define-constant ERR_APPROVER_NOT_FOUND (err u108))
(define-constant ERR_ALREADY_APPROVER (err u109))
(define-constant ERR_COMPLIANCE_FAILED (err u110))
(define-constant ERR_INVALID_STATUS (err u111))

;; Contract owner
(define-constant CONTRACT_OWNER tx-sender)

;; Invoice statuses
(define-constant STATUS_PENDING u1)
(define-constant STATUS_APPROVED u2)
(define-constant STATUS_REJECTED u3)
(define-constant STATUS_PAID u4)
(define-constant STATUS_CANCELLED u5)

;; Compliance flags
(define-constant COMPLIANCE_TAX_VERIFIED u1)
(define-constant COMPLIANCE_ANTI_FRAUD u2)
(define-constant COMPLIANCE_AUDIT_READY u4)

;; ============================================
;; Data Variables
;; ============================================

(define-data-var invoice-nonce uint u0)
(define-data-var required-approvals uint u2)
(define-data-var erp-webhook-enabled bool false)

;; ============================================
;; Data Maps
;; ============================================

;; Invoice data structure
(define-map invoices
    { invoice-id: uint }
    {
        issuer: principal,
        recipient: principal,
        amount: uint,
        description: (string-ascii 256),
        due-date: uint,
        created-at: uint,
        status: uint,
        approval-count: uint,
        rejection-count: uint,
        paid-at: (optional uint),
        compliance-flags: uint,
        external-ref: (string-ascii 128)
    }
)

;; Track approvers for the system
(define-map authorized-approvers
    { approver: principal }
    { active: bool, added-at: uint }
)

;; Track individual approvals per invoice
(define-map invoice-approvals
    { invoice-id: uint, approver: principal }
    { approved: bool, rejected: bool, timestamp: uint }
)

;; Compliance audit log
(define-map compliance-log
    { invoice-id: uint, log-index: uint }
    {
        timestamp: uint,
        check-type: (string-ascii 64),
        result: bool,
        auditor: principal
    }
)

;; ERP integration events
(define-map erp-events
    { event-id: uint }
    {
        invoice-id: uint,
        event-type: (string-ascii 32),
        timestamp: uint,
        data-hash: (buff 32)
    }
)

(define-data-var erp-event-nonce uint u0)
(define-data-var compliance-log-nonce uint u0)

;; ============================================
;; Private Functions
;; ============================================

(define-private (is-authorized-approver (approver principal))
    (match (map-get? authorized-approvers { approver: approver })
        entry (get active entry)
        false
    )
)

(define-private (has-sufficient-approvals (invoice-id uint))
    (match (map-get? invoices { invoice-id: invoice-id })
        invoice (>= (get approval-count invoice) (var-get required-approvals))
        false
    )
)

(define-private (emit-erp-event (invoice-id uint) (event-type (string-ascii 32)) (data-hash (buff 32)))
    (let
        (
            (event-id (+ (var-get erp-event-nonce) u1))
        )
        (map-set erp-events
            { event-id: event-id }
            {
                invoice-id: invoice-id,
                event-type: event-type,
                timestamp: stacks-block-height,
                data-hash: data-hash
            }
        )
        (var-set erp-event-nonce event-id)
        (ok event-id)
    )
)

;; ============================================
;; Read-Only Functions
;; ============================================

(define-read-only (get-invoice (invoice-id uint))
    (ok (map-get? invoices { invoice-id: invoice-id }))
)

(define-read-only (get-invoice-status (invoice-id uint))
    (match (map-get? invoices { invoice-id: invoice-id })
        invoice (ok (get status invoice))
        ERR_INVOICE_NOT_FOUND
    )
)

(define-read-only (get-approval-status (invoice-id uint) (approver principal))
    (ok (map-get? invoice-approvals { invoice-id: invoice-id, approver: approver }))
)

(define-read-only (is-approver (address principal))
    (ok (is-authorized-approver address))
)

(define-read-only (get-required-approvals)
    (ok (var-get required-approvals))
)

(define-read-only (get-compliance-log (invoice-id uint) (log-index uint))
    (ok (map-get? compliance-log { invoice-id: invoice-id, log-index: log-index }))
)

(define-read-only (get-erp-event (event-id uint))
    (ok (map-get? erp-events { event-id: event-id }))
)

(define-read-only (get-current-invoice-nonce)
    (ok (var-get invoice-nonce))
)

;; ============================================
;; Public Functions - Admin
;; ============================================

(define-public (add-approver (approver principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (not (is-authorized-approver approver)) ERR_ALREADY_APPROVER)
        (ok (map-set authorized-approvers
            { approver: approver }
            { active: true, added-at: stacks-block-height }
        ))
    )
)

(define-public (remove-approver (approver principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (is-authorized-approver approver) ERR_APPROVER_NOT_FOUND)
        (ok (map-set authorized-approvers
            { approver: approver }
            { active: false, added-at: stacks-block-height }
        ))
    )
)

(define-public (set-required-approvals (count uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (ok (var-set required-approvals count))
    )
)

(define-public (toggle-erp-webhook)
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (ok (var-set erp-webhook-enabled (not (var-get erp-webhook-enabled))))
    )
)

;; ============================================
;; Public Functions - Invoice Management
;; ============================================

(define-public (create-invoice
    (recipient principal)
    (amount uint)
    (description (string-ascii 256))
    (due-date uint)
    (external-ref (string-ascii 128))
)
    (let
        (
            (invoice-id (+ (var-get invoice-nonce) u1))
            (event-hash (sha256 (concat (concat (unwrap-panic (to-consensus-buff? invoice-id)) (unwrap-panic (to-consensus-buff? amount))) (unwrap-panic (to-consensus-buff? stacks-block-height)))))
        )
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (asserts! (> due-date stacks-block-height) ERR_INVOICE_EXPIRED)

        (map-set invoices
            { invoice-id: invoice-id }
            {
                issuer: tx-sender,
                recipient: recipient,
                amount: amount,
                description: description,
                due-date: due-date,
                created-at: stacks-block-height,
                status: STATUS_PENDING,
                approval-count: u0,
                rejection-count: u0,
                paid-at: none,
                compliance-flags: u0,
                external-ref: external-ref
            }
        )

        (var-set invoice-nonce invoice-id)

        ;; Emit ERP event if enabled
        (if (var-get erp-webhook-enabled)
            (unwrap-panic (emit-erp-event invoice-id "INVOICE_CREATED" event-hash))
            u0
        )

        (ok invoice-id)
    )
)

(define-public (approve-invoice (invoice-id uint))
    (let
        (
            (invoice (unwrap! (map-get? invoices { invoice-id: invoice-id }) ERR_INVOICE_NOT_FOUND))
            (existing-approval (map-get? invoice-approvals { invoice-id: invoice-id, approver: tx-sender }))
            (event-hash (sha256 (concat (unwrap-panic (to-consensus-buff? invoice-id)) (unwrap-panic (to-consensus-buff? stacks-block-height)))))
        )
        (asserts! (is-authorized-approver tx-sender) ERR_UNAUTHORIZED)
        (asserts! (is-eq (get status invoice) STATUS_PENDING) ERR_INVALID_STATUS)

        ;; Check if already approved or rejected
        (match existing-approval
            approval (asserts! (not (get approved approval)) ERR_ALREADY_APPROVED)
            true
        )

        ;; Record approval
        (map-set invoice-approvals
            { invoice-id: invoice-id, approver: tx-sender }
            { approved: true, rejected: false, timestamp: stacks-block-height }
        )

        ;; Increment approval count
        (map-set invoices
            { invoice-id: invoice-id }
            (merge invoice { approval-count: (+ (get approval-count invoice) u1) })
        )

        ;; Check if we have enough approvals to mark as approved
        (if (has-sufficient-approvals invoice-id)
            (begin
                (map-set invoices
                    { invoice-id: invoice-id }
                    (merge invoice {
                        approval-count: (+ (get approval-count invoice) u1),
                        status: STATUS_APPROVED
                    })
                )
                (if (var-get erp-webhook-enabled)
                    (unwrap-panic (emit-erp-event invoice-id "INVOICE_APPROVED" event-hash))
                    u0
                )
            )
            u0
        )

        (ok true)
    )
)

(define-public (reject-invoice (invoice-id uint))
    (let
        (
            (invoice (unwrap! (map-get? invoices { invoice-id: invoice-id }) ERR_INVOICE_NOT_FOUND))
            (existing-approval (map-get? invoice-approvals { invoice-id: invoice-id, approver: tx-sender }))
            (event-hash (sha256 (concat (unwrap-panic (to-consensus-buff? invoice-id)) (unwrap-panic (to-consensus-buff? stacks-block-height)))))
        )
        (asserts! (is-authorized-approver tx-sender) ERR_UNAUTHORIZED)
        (asserts! (is-eq (get status invoice) STATUS_PENDING) ERR_INVALID_STATUS)

        ;; Check if already rejected
        (match existing-approval
            approval (asserts! (not (get rejected approval)) ERR_ALREADY_REJECTED)
            true
        )

        ;; Record rejection
        (map-set invoice-approvals
            { invoice-id: invoice-id, approver: tx-sender }
            { approved: false, rejected: true, timestamp: stacks-block-height }
        )

        ;; Update invoice status
        (map-set invoices
            { invoice-id: invoice-id }
            (merge invoice {
                rejection-count: (+ (get rejection-count invoice) u1),
                status: STATUS_REJECTED
            })
        )

        ;; Emit ERP event
        (if (var-get erp-webhook-enabled)
            (unwrap-panic (emit-erp-event invoice-id "INVOICE_REJECTED" event-hash))
            u0
        )

        (ok true)
    )
)

(define-public (mark-as-paid (invoice-id uint))
    (let
        (
            (invoice (unwrap! (map-get? invoices { invoice-id: invoice-id }) ERR_INVOICE_NOT_FOUND))
            (event-hash (sha256 (concat (unwrap-panic (to-consensus-buff? invoice-id)) (unwrap-panic (to-consensus-buff? stacks-block-height)))))
        )
        (asserts! (or (is-eq tx-sender (get issuer invoice)) (is-eq tx-sender CONTRACT_OWNER)) ERR_UNAUTHORIZED)
        (asserts! (is-eq (get status invoice) STATUS_APPROVED) ERR_INSUFFICIENT_APPROVALS)

        (map-set invoices
            { invoice-id: invoice-id }
            (merge invoice {
                status: STATUS_PAID,
                paid-at: (some stacks-block-height)
            })
        )

        ;; Emit ERP event
        (if (var-get erp-webhook-enabled)
            (unwrap-panic (emit-erp-event invoice-id "INVOICE_PAID" event-hash))
            u0
        )

        (ok true)
    )
)

(define-public (cancel-invoice (invoice-id uint))
    (let
        (
            (invoice (unwrap! (map-get? invoices { invoice-id: invoice-id }) ERR_INVOICE_NOT_FOUND))
            (event-hash (sha256 (concat (unwrap-panic (to-consensus-buff? invoice-id)) (unwrap-panic (to-consensus-buff? stacks-block-height)))))
        )
        (asserts! (is-eq tx-sender (get issuer invoice)) ERR_UNAUTHORIZED)
        (asserts! (is-eq (get status invoice) STATUS_PENDING) ERR_INVALID_STATUS)

        (map-set invoices
            { invoice-id: invoice-id }
            (merge invoice { status: STATUS_CANCELLED })
        )

        ;; Emit ERP event
        (if (var-get erp-webhook-enabled)
            (unwrap-panic (emit-erp-event invoice-id "INVOICE_CANCELLED" event-hash))
            u0
        )

        (ok true)
    )
)

;; ============================================
;; Public Functions - Compliance
;; ============================================

(define-public (add-compliance-flag (invoice-id uint) (flag uint))
    (let
        (
            (invoice (unwrap! (map-get? invoices { invoice-id: invoice-id }) ERR_INVOICE_NOT_FOUND))
        )
        (asserts! (is-authorized-approver tx-sender) ERR_UNAUTHORIZED)

        (map-set invoices
            { invoice-id: invoice-id }
            (merge invoice {
                compliance-flags: (bit-or (get compliance-flags invoice) flag)
            })
        )

        (ok true)
    )
)

(define-public (log-compliance-check
    (invoice-id uint)
    (check-type (string-ascii 64))
    (result bool)
)
    (let
        (
            (log-index (+ (var-get compliance-log-nonce) u1))
        )
        (asserts! (is-authorized-approver tx-sender) ERR_UNAUTHORIZED)
        (asserts! (is-some (map-get? invoices { invoice-id: invoice-id })) ERR_INVOICE_NOT_FOUND)

        (map-set compliance-log
            { invoice-id: invoice-id, log-index: log-index }
            {
                timestamp: stacks-block-height,
                check-type: check-type,
                result: result,
                auditor: tx-sender
            }
        )

        (var-set compliance-log-nonce log-index)
        (ok log-index)
    )
)

;; ============================================
;; Initialization
;; ============================================

;; Add contract owner as first approver
(map-set authorized-approvers
    { approver: CONTRACT_OWNER }
    { active: true, added-at: u0 }
)
