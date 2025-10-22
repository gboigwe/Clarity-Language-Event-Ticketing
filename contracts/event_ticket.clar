;; Title: Event ticket Contract
;; Description: A event ticketting smart contract written in clarity smart contract language.

;; Contants

(define-constant contract-owner tx-sender)
;; ;; Error Constants
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exist (err u102))
(define-constant err-invalid-price (err u103))
(define-constant err-sold-out (err u104))
(define-constant err-not-authorized (err u106))
(define-constant err-ticket-used (err u107))
(define-constant err-event-inactive (err u108))
(define-constant err-not-for-resale (err u109))
(define-constant err-cannot-buy-own-ticket (err u110))
(define-constant err-event-not-cancelled (err u111))
(define-constant err-no-refund-request (err u112))
(define-constant err-refund-already-processed (err u113))
(define-constant err-refund-pending (err u114))


(define-constant platform-fee u200)

;; Data Variable
(define-data-var event-nonce uint u0)

(define-data-var ticket-nonce uint u0)


;; Data Maps
(define-map events uint {
    organizer: principal,
    name: (string-ascii 100),
    venue: (string-ascii 100),
    event-date: uint, ;; 24-hours - 144 block-height
    total-tickets: uint,
    tickets-sold: uint,
    is-active: bool
})

(define-map ticket-prices
    { event-id: uint, ticket-type: (string-ascii 20) }
    { price: uint, available: uint, sold: uint }
)

(define-map tickets uint {
    event-id: uint,
    owner: principal,
    ticket-type: (string-ascii 20),
    purchase-price: uint,
    is-used: bool,
    is-resale: bool
})

(define-map refund-requests uint {
    requester: principal,
    amount: uint,
    requested-at: uint,
    status: (string-ascii 20) ;; Pending, Rejected and Approved
 })

;; =================
;; Public Function =
;; =================

;; Admin Functions

;; Create Event
(define-public (create-event 
    (name (string-ascii 100)) 
    (venue (string-ascii 100)) 
    (event-date uint) 
    (total-tickets uint))

    (let
        (
            (event-id (var-get event-nonce))
        )

        (asserts! (> total-tickets u0) (err u105))

        (map-set events event-id 
            {
                organizer: tx-sender,
                name: name,
                venue: venue,
                event-date: event-date,
                total-tickets: total-tickets,
                tickets-sold: u0,
                is-active: true
            }
        )

        (var-set event-nonce (+ event-id u1))
        
        (ok event-id)
    )

)

;; Set Ticket Price
(define-public (set-ticket-price
    (event-id uint)
    (ticket-type (string-ascii 20))
    (price uint)
    (quantity uint))

    (let
        (
            (event (unwrap! (map-get? events event-id) err-not-found))
        )

        (asserts! (is-eq tx-sender (get organizer event)) err-owner-only)

        (asserts! (> price u0) err-invalid-price)

        (map-set ticket-prices
            { event-id: event-id, ticket-type: ticket-type }
            { price: price, available: quantity, sold: u0 }
        )

        (ok true)
    )
)

;; Cancel Event
(define-public (cancel-event (event-id uint))
    
    (let
        (
            (event (unwrap! (map-get? events event-id) err-not-found))
        )

        (asserts! (is-eq tx-sender (get organizer event)) err-owner-only)

        (asserts! (get is-active event) err-event-inactive)

        (map-set events event-id
            (merge event {is-active: false})
        )

        (ok true)
    )


)


;; Users Functions

;; Purchase Ticket
(define-public (purchase-ticket
    (event-id uint)
    (ticket-type (string-ascii 20)))

    (let
        (
            (event (unwrap! (map-get? events event-id) err-not-found))
            (price-info (unwrap! (map-get? ticket-prices
                {event-id: event-id, ticket-type: ticket-type}) err-not-found))
            (ticket-id (var-get ticket-nonce))
            (ticket-price (get price price-info))
            (available (get available price-info))
        )

        (asserts! (> available u0) err-sold-out)

        (try! (stx-transfer? ticket-price tx-sender (get organizer event)))

        (map-set tickets ticket-id 
            {
                event-id: event-id,
                owner: tx-sender,
                ticket-type: ticket-type,
                purchase-price: ticket-price,
                is-used: false,
                is-resale: false
            }
        )

        (var-set ticket-nonce (+ ticket-id u1))

        (map-set events event-id
            (merge event {tickets-sold: (+ (get tickets-sold event) u1) })
        )

        ;; Decreasing available tickets and increasing number of sold tickets
        (map-set ticket-prices 
            {event-id: event-id, ticket-type: ticket-type}
            (merge price-info
                {
                    available: (- available u1),
                    sold: (+ (get sold price-info) u1)
                }
            )
        )

        (ok ticket-id)
    )

)

;; List ticket for resale
(define-public (list-ticket-for-resale
    (ticket-id uint)
    (resale-price uint))

    (let
        (
            (ticket (unwrap! (map-get? tickets ticket-id) err-not-found))
        )

        (asserts! (is-eq tx-sender (get owner ticket)) err-not-authorized)

        (asserts! (not (get is-used ticket)) err-ticket-used)

        (asserts! (> resale-price u0) err-invalid-price)

        (map-set tickets ticket-id
            (merge ticket
                {
                    is-resale: true,
                    purchase-price: resale-price
                }
            )
        )
        
        (ok true)
    )

    
)

;; Buy A listed ticket for resale
(define-public (buy-resale-ticket (ticket-id uint))

    (let
        (
            (ticket (unwrap! (map-get? tickets ticket-id) err-not-found))
            (previous-owner (get owner ticket))
            (resale-price (get purchase-price ticket))

        )

        ;; Checking that ticket is listed for resale
        (asserts! (get is-resale ticket) err-not-for-resale)

        ;; Check that you cannot buy your own ticket
        (asserts! (not (is-eq tx-sender previous-owner)) err-cannot-buy-own-ticket)

        ;; Checking ticket has been used
        (asserts! (not (get is-used ticket)) err-ticket-used)

        ;; Buy the resaled ticket
        (try! (stx-transfer? resale-price tx-sender previous-owner))

        (map-set tickets ticket-id
            (merge ticket
                {
                    owner: tx-sender,
                    is-resale: false
                }
            )
        )
        
        (ok true)
    )
    
)

;; Use Ticket
(define-public (use-ticket (ticket-id uint))

    (let
        (
            (ticket (unwrap! (map-get? tickets ticket-id) err-not-found))
            (event (unwrap! (map-get? events (get event-id ticket)) err-not-found))
        )

        ;; Check that you are the organizer
        (asserts! (is-eq tx-sender (get organizer event)) err-owner-only)

        ;; Check that this ticket has not been used
        (asserts! (not (get is-used ticket)) err-ticket-used)

        ;; Check that an event is still active
        (asserts! (get is-active event) err-event-inactive)


        (map-set tickets ticket-id
            (merge
                ticket
                {is-used: true}
            )
        )
        
        (ok true)
    )

)

;; Request Refund
(define-public (request-refund (ticket-id uint))
    (let
        (
            (ticket (unwrap! (map-get? tickets ticket-id) err-not-found))
            (event (unwrap! (map-get? events (get event-id ticket)) err-not-found))
            (refund-amount (get purchase-price ticket))

        )

        ;; Check if ticket is the onwner
        (asserts! (is-eq tx-sender (get owner ticket)) err-not-authorized)

        ;; Check if this event is cancelled
        (asserts! (not (get is-active event)) err-event-not-cancelled)

        ;; Check that the ticket has not been used
        (asserts! (not (get is-used ticket)) err-ticket-used)

        ;; Check if the refund already exist
        ;; (asserts! (is-none (map-get? refund-request ticket-id)) err-refund-pending)

        ;; (map-set tickets ticket-id
        ;;     (merge ticket
        ;;         {
        ;;             is-used: true
        ;;         }
        ;;     )
        ;; )

        (map-set refund-requests ticket-id
            {
                requester: tx-sender,
                amount: refund-amount,
                requested-at: stacks-block-height,
                status: "pending"
            }
        )
        

        
        (ok true)
    )
)

(define-public (approve-refund (ticket-id uint))
    (let
        (
            (ticket (unwrap! (map-get? tickets ticket-id) err-not-found))
            (event (unwrap! (map-get? events (get event-id ticket)) err-not-found))
            (refund-request (unwrap! (map-get? refund-requests ticket-id) err-no-refund-request))
            (refund-amount (get purchase-price ticket))
            (ticket-owner (get requester refund-request))
        )

        (asserts! (is-eq tx-sender (get organizer event)) err-owner-only)

        (asserts! (is-eq (get status refund-request) "pending") err-refund-already-processed)
        
        (asserts! (not (get is-used ticket)) err-ticket-used)

        (try! (stx-transfer? refund-amount tx-sender ticket-owner))

        (map-set tickets ticket-id
            (merge ticket { is-used: true })
        )

        (map-set refund-requests  ticket-id
            (merge refund-request {status: "approved"})
        )

        (ok true)
    )
)

;; Reject the request
(define-public (reject-refund (ticket-id uint))
    ;; Login Here
    (ok true)
)

;; Transfer ticket to now onwner
(define-public (transfer-ticket
    (ticket-id uint)
    (recipient principal))

    (let
        (
            (ticket (unwrap! (map-get? tickets ticket-id) err-not-found))
        )

        (asserts! (is-eq tx-sender (get owner ticket)) err-not-authorized)

        (asserts! (not (get is-used ticket)) err-ticket-used)

        (asserts! (not (get is-resale ticket)) err-not-for-resale)

        ;; Check that the person transferring this ticket is not the same as the person receiving
        (asserts! (not (is-eq tx-sender recipient)) err-cannot-buy-own-ticket)


        (map-set tickets ticket-id
            (merge ticket
                {owner: recipient}
            )
        )

        (ok true)
    )
)

;; Remove ticket frm resale
(define-public (remove-from-resale (ticket-id uint))
    (let
        (
            (ticket (unwrap! (map-get? tickets ticket-id) err-not-found))
        )

        (asserts! (is-eq tx-sender (get owner ticket)) err-not-authorized)

        (asserts! (get is-resale ticket) err-not-for-resale)

        (asserts! (not (get is-used ticket)) err-ticket-used)

        (map-set tickets ticket-id
            (merge 
                ticket 
                { is-resale: false }
            )
        )

        (ok true)
    )
)


;; READ FUNCTIONS

;; Get Event
(define-read-only (get-event (event-id uint))
    (ok (map-get? events event-id))
)

;; Get Tickets Details
(define-read-only (get-ticket (ticket-id uint))
    (ok (map-get? tickets ticket-id))
)

;; Get Ticket Price
(define-read-only (get-ticket-price 
    (event-id uint)
    (ticket-type (string-ascii 20)))

    (ok (map-get? ticket-prices { event-id: event-id, ticket-type: ticket-type }))
)

(define-read-only (get-event-count)
    (ok (var-get event-nonce))
)

(define-read-only (get-ticket-count)
    (ok (var-get ticket-nonce))
)

(define-read-only (is-ticket-owner (ticket-id uint) (user principal))
    (match (map-get? tickets ticket-id)
        ticket (ok (is-eq (get owner ticket) user))
        (ok false)
    )
)

(define-read-only (get-refund-request (ticket-id uint))
    (ok (map-get? refund-requests ticket-id))
)

(define-read-only (pending-refund (ticket-id uint))
    (match (map-get? refund-requests ticket-id) 
        request (ok (is-eq (get status request) "pending"))
        (ok false)
    )
)

;; Private Funtions

;; Calculate Fee
(define-private (calculate-fee (amount uint))
    (/ (* amount platform-fee) u10000)
)

;; Take Home, fix the transfer with fee
;; Transfer Fee
(define-private (transfer-with-fee (amount uint) (sender principal) (recipient principal))
    ;; Logics and Implementations
    (ok true)
)
