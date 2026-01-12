;; Address Book with Checksum Validation
;; A robust contact management system with address validation

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-CONTACT-NOT-FOUND (err u101))
(define-constant ERR-CONTACT-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-NAME (err u103))
(define-constant ERR-INVALID-ADDRESS (err u104))
(define-constant ERR-CHECKSUM-MISMATCH (err u105))
(define-constant ERR-INVALID-PHONE (err u106))
(define-constant ERR-INVALID-EMAIL (err u107))
(define-constant ERR-MAX-CONTACTS-REACHED (err u108))
(define-constant ERR-INVALID-CONTACT-ID (err u109))
(define-constant ERR-INVALID-MAX-VALUE (err u110))

;; Data Variables
(define-data-var contact-counter uint u0)
(define-data-var max-contacts-per-user uint u100)

;; Data Maps
(define-map contacts
    { owner: principal, contact-id: uint }
    {
        name: (string-ascii 100),
        stx-address: principal,
        address-checksum: (buff 32),
        phone: (optional (string-ascii 20)),
        email: (optional (string-ascii 100)),
        notes: (optional (string-utf8 500)),
        created-at: uint,
        updated-at: uint,
        is-favorite: bool
    }
)

(define-map user-contact-count principal uint)

(define-map contact-name-index
    { owner: principal, name: (string-ascii 100) }
    uint
)

(define-map user-favorites
    { owner: principal, favorite-index: uint }
    uint
)

;; Private Functions

(define-private (calculate-address-checksum (address principal))
    (sha256 (get hash-bytes (unwrap-panic (principal-destruct? address))))
)

(define-private (validate-checksum (address principal) (provided-checksum (buff 32)))
    (is-eq (calculate-address-checksum address) provided-checksum)
)

(define-private (is-valid-name (name (string-ascii 100)))
    (and
        (> (len name) u0)
        (<= (len name) u100)
    )
)

(define-private (is-valid-phone (phone (string-ascii 20)))
    (and
        (>= (len phone) u7)
        (<= (len phone) u20)
    )
)

(define-private (is-valid-email (email (string-ascii 100)))
    (and
        (> (len email) u3)
        (<= (len email) u100)
    )
)

(define-private (is-valid-address (address principal))
    (is-standard address)
)

(define-private (is-valid-contact-id (contact-id uint))
    (< contact-id (var-get contact-counter))
)

(define-private (is-valid-notes (notes (optional (string-utf8 500))))
    (match notes
        some-notes (<= (len some-notes) u500)
        true
    )
)

(define-private (increment-contact-counter)
    (let ((current-count (var-get contact-counter)))
        (var-set contact-counter (+ current-count u1))
        current-count
    )
)

(define-private (get-user-contact-count (user principal))
    (default-to u0 (map-get? user-contact-count user))
)

(define-private (increment-user-contact-count (user principal))
    (let ((current-count (get-user-contact-count user)))
        (map-set user-contact-count user (+ current-count u1))
        (ok true)
    )
)

(define-private (decrement-user-contact-count (user principal))
    (let ((current-count (get-user-contact-count user)))
        (if (> current-count u0)
            (begin
                (map-set user-contact-count user (- current-count u1))
                (ok true)
            )
            (ok true)
        )
    )
)

;; Public Functions

(define-public (add-contact
    (name (string-ascii 100))
    (stx-address principal)
    (phone (optional (string-ascii 20)))
    (email (optional (string-ascii 100)))
    (notes (optional (string-utf8 500)))
)
    (let
        (
            (user-count (get-user-contact-count tx-sender))
        )
        (asserts! (is-valid-name name) ERR-INVALID-NAME)
        (asserts! (is-valid-address stx-address) ERR-INVALID-ADDRESS)
        (asserts! (is-valid-notes notes) ERR-INVALID-NAME)
        (asserts! (is-none (map-get? contact-name-index { owner: tx-sender, name: name })) ERR-CONTACT-ALREADY-EXISTS)
        (asserts! (< user-count (var-get max-contacts-per-user)) ERR-MAX-CONTACTS-REACHED)
        (asserts! (match phone some-phone (is-valid-phone some-phone) true) ERR-INVALID-PHONE)
        (asserts! (match email some-email (is-valid-email some-email) true) ERR-INVALID-EMAIL)
        
        (let
            (
                (contact-id (increment-contact-counter))
                (checksum (calculate-address-checksum stx-address))
            )
            (map-set contacts
                { owner: tx-sender, contact-id: contact-id }
                {
                    name: name,
                    stx-address: stx-address,
                    address-checksum: checksum,
                    phone: phone,
                    email: email,
                    notes: notes,
                    created-at: stacks-block-height,
                    updated-at: stacks-block-height,
                    is-favorite: false
                }
            )
            (map-set contact-name-index { owner: tx-sender, name: name } contact-id)
            (unwrap-panic (increment-user-contact-count tx-sender))
            (ok contact-id)
        )
    )
)

(define-public (update-contact
    (contact-id uint)
    (name (string-ascii 100))
    (stx-address principal)
    (phone (optional (string-ascii 20)))
    (email (optional (string-ascii 100)))
    (notes (optional (string-utf8 500)))
)
    (let
        (
            (existing-contact (unwrap! (map-get? contacts { owner: tx-sender, contact-id: contact-id }) ERR-CONTACT-NOT-FOUND))
            (old-name (get name existing-contact))
        )
        (asserts! (is-valid-contact-id contact-id) ERR-INVALID-CONTACT-ID)
        (asserts! (is-valid-name name) ERR-INVALID-NAME)
        (asserts! (is-valid-address stx-address) ERR-INVALID-ADDRESS)
        (asserts! (is-valid-notes notes) ERR-INVALID-NAME)
        (asserts! (match phone some-phone (is-valid-phone some-phone) true) ERR-INVALID-PHONE)
        (asserts! (match email some-email (is-valid-email some-email) true) ERR-INVALID-EMAIL)
        
        (let
            (
                (checksum (calculate-address-checksum stx-address))
            )
            (if (not (is-eq name old-name))
                (begin
                    (map-delete contact-name-index { owner: tx-sender, name: old-name })
                    (asserts! (is-none (map-get? contact-name-index { owner: tx-sender, name: name })) ERR-CONTACT-ALREADY-EXISTS)
                    (map-set contact-name-index { owner: tx-sender, name: name } contact-id)
                )
                true
            )
            
            (map-set contacts
                { owner: tx-sender, contact-id: contact-id }
                (merge existing-contact {
                    name: name,
                    stx-address: stx-address,
                    address-checksum: checksum,
                    phone: phone,
                    email: email,
                    notes: notes,
                    updated-at: stacks-block-height
                })
            )
            (ok true)
        )
    )
)

(define-public (delete-contact (contact-id uint))
    (begin
        (asserts! (is-valid-contact-id contact-id) ERR-INVALID-CONTACT-ID)
        (let
            (
                (contact (unwrap! (map-get? contacts { owner: tx-sender, contact-id: contact-id }) ERR-CONTACT-NOT-FOUND))
                (name (get name contact))
            )
            (map-delete contacts { owner: tx-sender, contact-id: contact-id })
            (map-delete contact-name-index { owner: tx-sender, name: name })
            (unwrap-panic (decrement-user-contact-count tx-sender))
            (ok true)
        )
    )
)

(define-public (toggle-favorite (contact-id uint))
    (begin
        (asserts! (is-valid-contact-id contact-id) ERR-INVALID-CONTACT-ID)
        (let
            (
                (contact (unwrap! (map-get? contacts { owner: tx-sender, contact-id: contact-id }) ERR-CONTACT-NOT-FOUND))
                (current-favorite (get is-favorite contact))
            )
            (map-set contacts
                { owner: tx-sender, contact-id: contact-id }
                (merge contact {
                    is-favorite: (not current-favorite),
                    updated-at: stacks-block-height
                })
            )
            (ok (not current-favorite))
        )
    )
)

(define-public (verify-address-checksum (contact-id uint) (provided-checksum (buff 32)))
    (begin
        (asserts! (is-valid-contact-id contact-id) ERR-INVALID-CONTACT-ID)
        (let
            (
                (contact (unwrap! (map-get? contacts { owner: tx-sender, contact-id: contact-id }) ERR-CONTACT-NOT-FOUND))
                (stored-checksum (get address-checksum contact))
            )
            (asserts! (is-eq stored-checksum provided-checksum) ERR-CHECKSUM-MISMATCH)
            (ok true)
        )
    )
)

(define-public (update-max-contacts (new-max uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (and (> new-max u0) (<= new-max u10000)) ERR-INVALID-MAX-VALUE)
        (var-set max-contacts-per-user new-max)
        (ok true)
    )
)

;; Read-Only Functions

(define-read-only (get-contact (owner principal) (contact-id uint))
    (ok (map-get? contacts { owner: owner, contact-id: contact-id }))
)

(define-read-only (get-contact-by-name (owner principal) (name (string-ascii 100)))
    (match (map-get? contact-name-index { owner: owner, name: name })
        contact-id (ok (map-get? contacts { owner: owner, contact-id: contact-id }))
        (ok none)
    )
)

(define-read-only (get-contact-count (owner principal))
    (ok (get-user-contact-count owner))
)

(define-read-only (get-address-checksum (address principal))
    (ok (calculate-address-checksum address))
)

(define-read-only (verify-checksum (address principal) (checksum (buff 32)))
    (ok (validate-checksum address checksum))
)

(define-read-only (get-max-contacts)
    (ok (var-get max-contacts-per-user))
)

(define-read-only (get-total-contacts)
    (ok (var-get contact-counter))
)

(define-read-only (get-contract-owner)
    (ok CONTRACT-OWNER)
)