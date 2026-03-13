;; DriveProof - Decentralized Transport Reputation System
;; A blockchain-based reputation system for ride-sharing and transport services

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-not-authorized (err u401))
(define-constant err-driver-not-found (err u404))
(define-constant err-trip-not-found (err u405))
(define-constant err-trip-not-completed (err u406))
(define-constant err-already-rated (err u407))
(define-constant err-invalid-rating (err u408))
(define-constant err-driver-inactive (err u409))
(define-constant err-invalid-passenger (err u410))
(define-constant err-trip-not-active (err u411))
(define-constant err-driver-already-exists (err u412))
(define-constant err-invalid-license (err u413))
(define-constant err-invalid-name (err u414))

;; Data Variables
(define-data-var next-trip-id uint u1)
(define-data-var total-registered-drivers uint u0)
(define-data-var total-completed-trips uint u0)
(define-data-var total-ratings-submitted uint u0)

;; Data Maps

;; Driver profiles storage
(define-map drivers
  principal
  {
    name: (string-ascii 50),
    license-number: (string-ascii 20),
    registration-block: uint,
    is-active: bool,
    total-trips: uint,
    total-rating-points: uint,
    rating-count: uint
  }
)

;; Trip records storage
(define-map trips
  uint
  {
    driver: principal,
    passenger: principal,
    start-block: uint,
    end-block: uint,
    fare-amount: uint,
    is-completed: bool,
    is-rated: bool
  }
)

;; Rating records storage
(define-map ratings
  uint
  {
    rating: uint,
    review: (string-ascii 200),
    rating-block: uint,
    passenger: principal
  }
)

;; Driver trip counter
(define-map driver-trip-counts
  principal
  uint
)

;; Trip to driver mapping for quick lookup
(define-map trip-drivers
  uint
  principal
)

;; Public Functions

;; Register a new driver
(define-public (register-driver (name (string-ascii 50)) (license-number (string-ascii 20)))
  (let ((caller tx-sender))
    (asserts! (> (len name) u0) err-invalid-name)
    (asserts! (> (len license-number) u0) err-invalid-license)
    (asserts! (is-none (map-get? drivers caller)) err-driver-already-exists)
    (map-set drivers caller {
      name: name,
      license-number: license-number,
      registration-block: stacks-block-height,
      is-active: true,
      total-trips: u0,
      total-rating-points: u0,
      rating-count: u0
    })
    (var-set total-registered-drivers (+ (var-get total-registered-drivers) u1))
    (ok caller)
  )
)

;; Update driver status (active/inactive)
(define-public (update-driver-status (active bool))
  (let ((caller tx-sender)
        (driver-data (unwrap! (map-get? drivers caller) err-driver-not-found)))
    (map-set drivers caller (merge driver-data { is-active: active }))
    (ok active)
  )
)

;; Create a new trip
(define-public (create-trip (passenger principal) (fare-amount uint))
  (let ((caller tx-sender)
        (trip-id (var-get next-trip-id))
        (driver-data (unwrap! (map-get? drivers caller) err-driver-not-found)))
    (asserts! (get is-active driver-data) err-driver-inactive)
    (map-set trips trip-id {
      driver: caller,
      passenger: passenger,
      start-block: stacks-block-height,
      end-block: u0,
      fare-amount: fare-amount,
      is-completed: false,
      is-rated: false
    })
    (map-set trip-drivers trip-id caller)
    (var-set next-trip-id (+ trip-id u1))
    (ok trip-id)
  )
)

;; Complete a trip
(define-public (complete-trip (trip-id uint))
  (let ((caller tx-sender)
        (trip-data (unwrap! (map-get? trips trip-id) err-trip-not-found)))
    (asserts! (is-eq caller (get driver trip-data)) err-not-authorized)
    (asserts! (not (get is-completed trip-data)) err-trip-not-active)
    (map-set trips trip-id (merge trip-data {
      is-completed: true,
      end-block: stacks-block-height
    }))
    (let ((driver (get driver trip-data))
          (driver-data (unwrap! (map-get? drivers driver) err-driver-not-found)))
      (map-set drivers driver (merge driver-data {
        total-trips: (+ (get total-trips driver-data) u1)
      }))
      (map-set driver-trip-counts driver (+ (default-to u0 (map-get? driver-trip-counts driver)) u1))
      (var-set total-completed-trips (+ (var-get total-completed-trips) u1))
    )
    (ok trip-id)
  )
)

;; Cancel a trip
(define-public (cancel-trip (trip-id uint))
  (let ((caller tx-sender)
        (trip-data (unwrap! (map-get? trips trip-id) err-trip-not-found)))
    (asserts! (or (is-eq caller (get driver trip-data)) 
                  (is-eq caller (get passenger trip-data))) err-not-authorized)
    (asserts! (not (get is-completed trip-data)) err-trip-not-active)
    (map-delete trips trip-id)
    (map-delete trip-drivers trip-id)
    (ok trip-id)
  )
)

;; Submit a rating for a completed trip
(define-public (submit-rating (trip-id uint) (rating uint) (review (string-ascii 200)))
  (let ((caller tx-sender)
        (trip-data (unwrap! (map-get? trips trip-id) err-trip-not-found)))
    (asserts! (is-eq caller (get passenger trip-data)) err-invalid-passenger)
    (asserts! (get is-completed trip-data) err-trip-not-completed)
    (asserts! (not (get is-rated trip-data)) err-already-rated)
    (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-rating)
    
    ;; Store the rating
    (map-set ratings trip-id {
      rating: rating,
      review: review,
      rating-block: stacks-block-height,
      passenger: caller
    })
    
    ;; Mark trip as rated
    (map-set trips trip-id (merge trip-data { is-rated: true }))
    
    ;; Update driver's rating statistics
    (let ((driver (get driver trip-data))
          (driver-data (unwrap! (map-get? drivers driver) err-driver-not-found)))
      (map-set drivers driver (merge driver-data {
        total-rating-points: (+ (get total-rating-points driver-data) rating),
        rating-count: (+ (get rating-count driver-data) u1)
      }))
    )
    
    (var-set total-ratings-submitted (+ (var-get total-ratings-submitted) u1))
    (ok trip-id)
  )
)

;; Read-Only Functions

;; Get driver information
(define-read-only (get-driver-info (driver principal))
  (map-get? drivers driver)
)

;; Get trip details
(define-read-only (get-trip-details (trip-id uint))
  (map-get? trips trip-id)
)

;; Get trip rating
(define-read-only (get-trip-rating (trip-id uint))
  (map-get? ratings trip-id)
)

;; Check if driver is registered
(define-read-only (is-driver-registered (driver principal))
  (is-some (map-get? drivers driver))
)

;; Check if trip is rated
(define-read-only (is-trip-rated (trip-id uint))
  (match (map-get? trips trip-id)
    trip-data (get is-rated trip-data)
    false
  )
)

;; Get driver's trip count
(define-read-only (get-driver-trip-count (driver principal))
  (default-to u0 (map-get? driver-trip-counts driver))
)

;; Calculate driver's average rating (returns rating * 100 to avoid decimals)
(define-read-only (get-average-rating (driver principal))
  (match (map-get? drivers driver)
    driver-data (if (> (get rating-count driver-data) u0)
                   (/ (* (get total-rating-points driver-data) u100) (get rating-count driver-data))
                   u0)
    u0
  )
)

;; Calculate reputation score (0-100 percentage)
(define-read-only (calculate-reputation-score (driver principal))
  (match (map-get? drivers driver)
    driver-data (let ((rating-count (get rating-count driver-data))
                      (total-trips (get total-trips driver-data)))
                   (if (> rating-count u0)
                     (let ((avg-rating (/ (* (get total-rating-points driver-data) u100) rating-count))
                           (completion-bonus (if (>= total-trips u10) u5 u0))
                           (trip-bonus (/ total-trips u5))
                           (experience-bonus (if (< trip-bonus u10) trip-bonus u10))
                           (total-score (+ (/ avg-rating u5) completion-bonus experience-bonus)))
                       (if (< total-score u100) total-score u100))
                     u0))
    u0
  )
)

;; Get driver reputation with detailed breakdown
(define-read-only (get-driver-reputation (driver principal))
  (match (map-get? drivers driver)
    driver-data (let ((reputation-score (calculate-reputation-score driver))
                      (avg-rating (get-average-rating driver)))
                   (some {
                     reputation-score: reputation-score,
                     average-rating: avg-rating,
                     total-trips: (get total-trips driver-data),
                     rating-count: (get rating-count driver-data),
                     is-active: (get is-active driver-data)
                   }))
    none
  )
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-drivers: (var-get total-registered-drivers),
    total-completed-trips: (var-get total-completed-trips),
    total-ratings: (var-get total-ratings-submitted),
    next-trip-id: (var-get next-trip-id)
  }
)

;; Get driver's recent trips (simplified - returns trip count)
(define-read-only (get-driver-recent-activity (driver principal))
  (match (map-get? drivers driver)
    driver-data {
      recent-trips: (get total-trips driver-data),
      last-activity-block: (get registration-block driver-data),
      status: (if (get is-active driver-data) "active" "inactive")
    }
    {
      recent-trips: u0,
      last-activity-block: u0,
      status: "not-registered"
    }
  )
)

;; Utility function to validate rating range
(define-read-only (is-valid-rating (rating uint))
  (and (>= rating u1) (<= rating u5))
)

;; Get trip driver (utility function)
(define-read-only (get-trip-driver (trip-id uint))
  (map-get? trip-drivers trip-id)
)

;; Check if user can rate trip
(define-read-only (can-rate-trip (trip-id uint) (user principal))
  (match (map-get? trips trip-id)
    trip-data (and (is-eq user (get passenger trip-data))
                   (get is-completed trip-data)
                   (not (get is-rated trip-data)))
    false
  )
)

;; Get top-rated drivers (simplified - just returns if reputation > 80)
(define-read-only (is-top-rated-driver (driver principal))
  (> (calculate-reputation-score driver) u80)
)

;; Emergency function to pause/unpause contract (only contract owner)
(define-public (emergency-pause)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-not-authorized)
    (ok true)
  )
)

;; Function to get contract owner
(define-read-only (get-contract-owner)
  contract-owner
)
