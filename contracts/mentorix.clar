;; title: Mentorix - Tokenized Peer Mentorship System
;; version: 1.0.0
;; summary: A blockchain-based peer mentorship platform with tokenized incentives
;; description: Mentorix enables users to earn credits for mentoring and spend credits to receive mentorship

;; Error constants
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-insufficient-balance (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-session-not-pending (err u105))
(define-constant err-mentor-not-available (err u106))
(define-constant err-already-exists (err u107))

;; Contract owner
(define-constant contract-owner tx-sender)

;; Session status constants
(define-constant session-pending u0)
(define-constant session-completed u1)
(define-constant session-cancelled u2)

;; Data variables
(define-data-var session-counter uint u0)
(define-data-var total-mentors uint u0)
(define-data-var total-sessions uint u0)

;; Credit balances for users
(define-map credit-balances principal uint)

;; Mentor profiles
(define-map mentors principal {
  expertise: (list 10 (string-ascii 50)),
  hourly-rate: uint,
  description: (string-ascii 500),
  available: bool,
  total-sessions: uint,
  rating-sum: uint,
  rating-count: uint,
  joined-at: uint
})

;; Mentorship sessions
(define-map sessions uint {
  mentor: principal,
  mentee: principal,
  duration: uint,
  total-cost: uint,
  description: (string-ascii 500),
  status: uint,
  created-at: uint,
  completed-at: (optional uint),
  rating: (optional uint),
  feedback: (optional (string-ascii 500))
})

;; User statistics
(define-map user-stats principal {
  sessions-as-mentor: uint,
  sessions-as-mentee: uint,
  total-earned: uint,
  total-spent: uint,
  join-date: uint
})

;; Session participants tracking
(define-map session-participants { session-id: uint, participant: principal } bool)

;; Admin function to mint credits for users
(define-public (mint-credits (recipient principal) (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-input)
    (let ((current-balance (default-to u0 (map-get? credit-balances recipient))))
      (map-set credit-balances recipient (+ current-balance amount))
      (ok amount)
    )
  )
)

;; Transfer credits between users
(define-public (transfer-credits (recipient principal) (amount uint))
  (let (
    (sender-balance (default-to u0 (map-get? credit-balances tx-sender)))
    (recipient-balance (default-to u0 (map-get? credit-balances recipient)))
  )
    (asserts! (>= sender-balance amount) err-insufficient-balance)
    (asserts! (> amount u0) err-invalid-input)
    (map-set credit-balances tx-sender (- sender-balance amount))
    (map-set credit-balances recipient (+ recipient-balance amount))
    (ok amount)
  )
)

;; Register as a mentor
(define-public (register-mentor (expertise (list 10 (string-ascii 50))) (hourly-rate uint) (description (string-ascii 500)))
  (let ((existing-mentor (map-get? mentors tx-sender)))
    (asserts! (is-none existing-mentor) err-already-exists)
    (asserts! (> hourly-rate u0) err-invalid-input)
    (asserts! (> (len expertise) u0) err-invalid-input)
    (map-set mentors tx-sender {
      expertise: expertise,
      hourly-rate: hourly-rate,
      description: description,
      available: true,
      total-sessions: u0,
      rating-sum: u0,
      rating-count: u0,
      joined-at: stacks-block-height
    })
    (map-set user-stats tx-sender (merge
      (default-to {
        sessions-as-mentor: u0,
        sessions-as-mentee: u0,
        total-earned: u0,
        total-spent: u0,
        join-date: stacks-block-height
      } (map-get? user-stats tx-sender))
      { join-date: stacks-block-height }
    ))
    (var-set total-mentors (+ (var-get total-mentors) u1))
    (ok true)
  )
)

;; Update mentor availability status
(define-public (update-mentor-status (available bool))
  (let ((mentor-info (unwrap! (map-get? mentors tx-sender) err-not-found)))
    (map-set mentors tx-sender (merge mentor-info { available: available }))
    (ok available)
  )
)

;; Create a mentorship session
(define-public (create-session (mentor principal) (duration uint) (description (string-ascii 500)))
  (let (
    (mentor-info (unwrap! (map-get? mentors mentor) err-not-found))
    (session-id (+ (var-get session-counter) u1))
    (total-cost (* (get hourly-rate mentor-info) duration))
    (mentee-balance (default-to u0 (map-get? credit-balances tx-sender)))
  )
    (asserts! (get available mentor-info) err-mentor-not-available)
    (asserts! (> duration u0) err-invalid-input)
    (asserts! (>= mentee-balance total-cost) err-insufficient-balance)
    (asserts! (not (is-eq tx-sender mentor)) err-invalid-input)
    
    ;; Deduct credits from mentee
    (map-set credit-balances tx-sender (- mentee-balance total-cost))
    
    ;; Create session
    (map-set sessions session-id {
      mentor: mentor,
      mentee: tx-sender,
      duration: duration,
      total-cost: total-cost,
      description: description,
      status: session-pending,
      created-at: stacks-block-height,
      completed-at: none,
      rating: none,
      feedback: none
    })
    
    ;; Track participants
    (map-set session-participants { session-id: session-id, participant: mentor } true)
    (map-set session-participants { session-id: session-id, participant: tx-sender } true)
    
    ;; Update counters
    (var-set session-counter session-id)
    (var-set total-sessions (+ (var-get total-sessions) u1))
    
    ;; Update user stats
    (map-set user-stats tx-sender (merge
      (default-to {
        sessions-as-mentor: u0,
        sessions-as-mentee: u0,
        total-earned: u0,
        total-spent: u0,
        join-date: stacks-block-height
      } (map-get? user-stats tx-sender))
      {
        sessions-as-mentee: (+ (get sessions-as-mentee (default-to { sessions-as-mentor: u0, sessions-as-mentee: u0, total-earned: u0, total-spent: u0, join-date: stacks-block-height } (map-get? user-stats tx-sender))) u1),
        total-spent: (+ (get total-spent (default-to { sessions-as-mentor: u0, sessions-as-mentee: u0, total-earned: u0, total-spent: u0, join-date: stacks-block-height } (map-get? user-stats tx-sender))) total-cost)
      }
    ))
    
    (ok session-id)
  )
)

;; Complete a mentorship session
(define-public (complete-session (session-id uint))
  (let (
    (session-info (unwrap! (map-get? sessions session-id) err-not-found))
    (mentor (get mentor session-info))
    (mentee (get mentee session-info))
    (total-cost (get total-cost session-info))
  )
    (asserts! (is-eq (get status session-info) session-pending) err-session-not-pending)
    (asserts! (or (is-eq tx-sender mentor) (is-eq tx-sender mentee)) err-unauthorized)
    
    ;; Transfer credits to mentor
    (let ((mentor-balance (default-to u0 (map-get? credit-balances mentor))))
      (map-set credit-balances mentor (+ mentor-balance total-cost))
    )
    
    ;; Update session status
    (map-set sessions session-id (merge session-info {
      status: session-completed,
      completed-at: (some stacks-block-height)
    }))
    
    ;; Update mentor stats
    (let ((mentor-info (unwrap! (map-get? mentors mentor) err-not-found)))
      (map-set mentors mentor (merge mentor-info {
        total-sessions: (+ (get total-sessions mentor-info) u1)
      }))
    )
    
    ;; Update mentor user stats
    (map-set user-stats mentor (merge
      (default-to {
        sessions-as-mentor: u0,
        sessions-as-mentee: u0,
        total-earned: u0,
        total-spent: u0,
        join-date: stacks-block-height
      } (map-get? user-stats mentor))
      {
        sessions-as-mentor: (+ (get sessions-as-mentor (default-to { sessions-as-mentor: u0, sessions-as-mentee: u0, total-earned: u0, total-spent: u0, join-date: stacks-block-height } (map-get? user-stats mentor))) u1),
        total-earned: (+ (get total-earned (default-to { sessions-as-mentor: u0, sessions-as-mentee: u0, total-earned: u0, total-spent: u0, join-date: stacks-block-height } (map-get? user-stats mentor))) total-cost)
      }
    ))
    
    (ok true)
  )
)

;; Cancel a pending session
(define-public (cancel-session (session-id uint))
  (let (
    (session-info (unwrap! (map-get? sessions session-id) err-not-found))
    (mentee (get mentee session-info))
    (total-cost (get total-cost session-info))
  )
    (asserts! (is-eq (get status session-info) session-pending) err-session-not-pending)
    (asserts! (or (is-eq tx-sender (get mentor session-info)) (is-eq tx-sender mentee)) err-unauthorized)
    
    ;; Refund credits to mentee
    (let ((mentee-balance (default-to u0 (map-get? credit-balances mentee))))
      (map-set credit-balances mentee (+ mentee-balance total-cost))
    )
    
    ;; Update session status
    (map-set sessions session-id (merge session-info { status: session-cancelled }))
    
    ;; Update mentee stats (reduce spent amount)
    (map-set user-stats mentee (merge
      (default-to {
        sessions-as-mentor: u0,
        sessions-as-mentee: u0,
        total-earned: u0,
        total-spent: u0,
        join-date: stacks-block-height
      } (map-get? user-stats mentee))
      {
        sessions-as-mentee: (- (get sessions-as-mentee (default-to { sessions-as-mentor: u0, sessions-as-mentee: u0, total-earned: u0, total-spent: u0, join-date: stacks-block-height } (map-get? user-stats mentee))) u1),
        total-spent: (- (get total-spent (default-to { sessions-as-mentor: u0, sessions-as-mentee: u0, total-earned: u0, total-spent: u0, join-date: stacks-block-height } (map-get? user-stats mentee))) total-cost)
      }
    ))
    
    (ok true)
  )
)

;; Rate a completed session
(define-public (rate-session (session-id uint) (rating uint) (feedback (optional (string-ascii 500))))
  (let (
    (session-info (unwrap! (map-get? sessions session-id) err-not-found))
    (mentor (get mentor session-info))
  )
    (asserts! (is-eq tx-sender (get mentee session-info)) err-unauthorized)
    (asserts! (is-eq (get status session-info) session-completed) err-invalid-input)
    (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-input)
    (asserts! (is-none (get rating session-info)) err-already-exists)
    
    ;; Update session with rating
    (map-set sessions session-id (merge session-info {
      rating: (some rating),
      feedback: feedback
    }))
    
    ;; Update mentor rating
    (let ((mentor-info (unwrap! (map-get? mentors mentor) err-not-found)))
      (map-set mentors mentor (merge mentor-info {
        rating-sum: (+ (get rating-sum mentor-info) rating),
        rating-count: (+ (get rating-count mentor-info) u1)
      }))
    )
    
    (ok true)
  )
)

;; Read-only functions

;; Get user's credit balance
(define-read-only (get-balance (user principal))
  (default-to u0 (map-get? credit-balances user))
)

;; Get mentor information
(define-read-only (get-mentor-info (mentor principal))
  (map-get? mentors mentor)
)

;; Get session information
(define-read-only (get-session-info (session-id uint))
  (map-get? sessions session-id)
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (map-get? user-stats user)
)

;; Get mentor's average rating
(define-read-only (get-mentor-rating (mentor principal))
  (let ((mentor-info (map-get? mentors mentor)))
    (match mentor-info
      mentor-data (if (> (get rating-count mentor-data) u0)
        (some (/ (get rating-sum mentor-data) (get rating-count mentor-data)))
        none
      )
      none
    )
  )
)

;; Check if user is a registered mentor
(define-read-only (is-mentor (user principal))
  (is-some (map-get? mentors user))
)

;; Get total number of mentors
(define-read-only (get-total-mentors)
  (var-get total-mentors)
)

;; Get total number of sessions
(define-read-only (get-total-sessions)
  (var-get total-sessions)
)

;; Get current session counter
(define-read-only (get-session-counter)
  (var-get session-counter)
)

;; Check if user is participant in session
(define-read-only (is-session-participant (session-id uint) (user principal))
  (default-to false (map-get? session-participants { session-id: session-id, participant: user }))
)

;; Get contract owner
(define-read-only (get-contract-owner)
  contract-owner
)

;; Get session status constants for reference
(define-read-only (get-session-status-pending)
  session-pending
)

(define-read-only (get-session-status-completed)
  session-completed
)

(define-read-only (get-session-status-cancelled)
  session-cancelled
)

