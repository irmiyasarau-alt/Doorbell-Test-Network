;; Simple Doorbell Test Network
;; Neighbor assistance system for testing home security and delivery systems

(define-constant ERR_NOT_FOUND (err u404))
(define-constant ERR_UNAUTHORIZED (err u401))
(define-constant ERR_INVALID_REQUEST (err u400))

(define-map test-requests
  { request-id: uint }
  {
    requester: principal,
    helper: (optional principal),
    request-type: (string-ascii 50),
    scheduled-block: uint,
    status: (string-ascii 20),
    created-at: uint
  }
)

(define-map user-responses
  { request-id: uint, responder: principal }
  {
    response-time: uint,
    success: bool,
    notes: (string-ascii 200)
  }
)

(define-data-var next-request-id uint u1)

(define-public (create-test-request (request-type (string-ascii 50)) (scheduled-block uint))
  (let ((request-id (var-get next-request-id)))
    (map-set test-requests
      { request-id: request-id }
      {
        requester: tx-sender,
        helper: none,
        request-type: request-type,
        scheduled-block: scheduled-block,
        status: "pending",
        created-at: stacks-block-height
      }
    )
    (var-set next-request-id (+ request-id u1))
    (ok request-id)
  )
)

(define-public (accept-request (request-id uint))
  (match (map-get? test-requests { request-id: request-id })
    request
    (if (is-eq (get status request) "pending")
      (begin
        (map-set test-requests
          { request-id: request-id }
          (merge request { helper: (some tx-sender), status: "accepted" })
        )
        (ok true)
      )
      ERR_INVALID_REQUEST
    )
    ERR_NOT_FOUND
  )
)

(define-public (submit-response (request-id uint) (success bool) (notes (string-ascii 200)))
  (match (map-get? test-requests { request-id: request-id })
    request
    (if (is-eq (some tx-sender) (get helper request))
      (begin
        (map-set user-responses
          { request-id: request-id, responder: tx-sender }
          {
            response-time: stacks-block-height,
            success: success,
            notes: notes
          }
        )
        (map-set test-requests
          { request-id: request-id }
          (merge request { status: "completed" })
        )
        (ok true)
      )
      ERR_UNAUTHORIZED
    )
    ERR_NOT_FOUND
  )
)

(define-read-only (get-request (request-id uint))
  (map-get? test-requests { request-id: request-id })
)

(define-read-only (get-response (request-id uint) (responder principal))
  (map-get? user-responses { request-id: request-id, responder: responder })
)

(define-read-only (get-pending-requests)
  (ok "pending")
)
