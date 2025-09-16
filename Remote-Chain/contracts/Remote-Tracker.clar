;; Decentral Work Protocol - Blockchain-based Remote Team Management System Contract
;; Enables decentralized project coordination, task assignment, performance tracking,
;; reputation management, and automated cryptocurrency payments for distributed teams

;; Error definitions
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-PROJECT-NOT-FOUND (err u101))
(define-constant ERR-TASK-NOT-FOUND (err u102))
(define-constant ERR-INVALID-STATUS-CHANGE (err u103))
(define-constant ERR-INSUFFICIENT-PROJECT-FUNDS (err u104))
(define-constant ERR-PROJECT-ALREADY-EXISTS (err u105))
(define-constant ERR-TASK-ALREADY-EXISTS (err u106))
(define-constant ERR-INVALID-PARAMETERS (err u107))
(define-constant ERR-MEMBER-ALREADY-EXISTS (err u108))
(define-constant ERR-PROJECT-TEAM-FULL (err u109))

;; System configuration
(define-constant maximum-team-members u20)
(define-constant minimum-rating-value u1)
(define-constant maximum-rating-value u5)
(define-constant project-counter-key "project-sequence")
(define-constant active-project-status "active")
(define-constant pending-task-status "pending")
(define-constant completed-task-status "completed")

;; Project management data structure
(define-map project-registry
    { project-id: uint }
    {
        project-owner: principal,
        project-name: (string-ascii 50),
        project-details: (string-ascii 500),
        total-budget: uint,
        current-status: (string-ascii 20),
        creation-height: uint,
        team-members: (list 20 principal)
    }
)

;; Task tracking system
(define-map task-registry
    { parent-project-id: uint, task-id: uint }
    {
        assigned-worker: principal,
        task-name: (string-ascii 50),
        task-description: (string-ascii 500),
        deadline-height: uint,
        payment-amount: uint,
        task-status: (string-ascii 20),
        creation-height: uint
    }
)

;; Sequence management for unique IDs
(define-map sequence-counters
    { counter-type: (string-ascii 20) }
    { current-value: uint }
)

;; Task sequence per project
(define-map project-task-counters
    { project-id: uint }
    { next-task-number: uint }
)

;; Worker reputation and analytics
(define-map worker-profiles
    { worker-address: principal }
    {
        completed-tasks: uint,
        total-earned: uint,
        average-rating: uint,
        rating-count: uint
    }
)

;; Core validation functions
(define-private (is-project-owner (project-id uint) (user principal))
    (match (map-get? project-registry { project-id: project-id })
        project-info (is-eq (get project-owner project-info) user)
        false
    )
)

(define-private (is-project-member (project-id uint) (user principal))
    (match (map-get? project-registry { project-id: project-id })
        project-info (or
            (is-eq (get project-owner project-info) user)
            (is-some (index-of (get team-members project-info) user))
        )
        false
    )
)

(define-private (validate-project-data (name (string-ascii 50)) (description (string-ascii 500)) (budget uint))
    (and 
        (> (len name) u0)
        (> (len description) u0)
        (> budget u0)
    )
)

(define-private (validate-task-assignment (project-info {project-owner: principal, project-name: (string-ascii 50), project-details: (string-ascii 500), total-budget: uint, current-status: (string-ascii 20), creation-height: uint, team-members: (list 20 principal)}) (name (string-ascii 50)) (description (string-ascii 500)) (worker principal) (deadline uint) (payment uint))
    (and 
        (> (len name) u0)
        (> (len description) u0)
        (> deadline block-height)
        (> payment u0)
        (or
            (is-eq worker (get project-owner project-info))
            (is-some (index-of (get team-members project-info) worker))
        )
    )
)

(define-private (validate-input-parameters (name-param (optional (string-ascii 50))) (desc-param (optional (string-ascii 500))) (budget-param (optional uint)) (project-param (optional uint)) (task-param (optional uint)) (status-param (optional (string-ascii 20))) (user-param (optional principal)) (rating-param (optional uint)))
    (let ((name-valid (match name-param
                        value (> (len value) u0)
                        true))
          (desc-valid (match desc-param
                        value (> (len value) u0)
                        true))
          (budget-valid (match budget-param
                          value (> value u0)
                          true))
          (project-valid (match project-param
                           value (>= value u0)
                           true))
          (task-valid (match task-param
                        value (>= value u0)
                        true))
          (status-valid (match status-param
                          value (> (len value) u0)
                          true))
          (rating-valid (match rating-param
                          value (and (>= value minimum-rating-value) 
                                   (<= value maximum-rating-value))
                          true)))
        (and name-valid desc-valid budget-valid project-valid task-valid status-valid rating-valid)))

;; ID generation system
(define-private (get-next-project-id)
    (let ((current-counter (default-to { current-value: u0 } 
                                     (map-get? sequence-counters { counter-type: project-counter-key }))))
        (begin
            (map-set sequence-counters 
                    { counter-type: project-counter-key } 
                    { current-value: (+ (get current-value current-counter) u1) })
            (get current-value current-counter)
        )
    )
)

(define-private (get-next-task-id (project-id uint))
    (match (map-get? project-registry { project-id: project-id })
        project-data 
            (let ((task-counter (default-to { next-task-number: u0 } 
                                          (map-get? project-task-counters { project-id: project-id }))))
                (begin
                    (map-set project-task-counters 
                            { project-id: project-id } 
                            { next-task-number: (+ (get next-task-number task-counter) u1) })
                    (ok (get next-task-number task-counter))
                )
            )
        ERR-PROJECT-NOT-FOUND
    )
)

;; Project lifecycle management
(define-public (create-project (name (string-ascii 50)) (description (string-ascii 500)) (budget uint))
    (let ((new-project-id (get-next-project-id))
          (creator tx-sender))
        (asserts! (validate-input-parameters (some name) (some description) 
                                            (some budget) none none none none none) 
                 ERR-INVALID-PARAMETERS)
        (asserts! (validate-project-data name description budget)
                 ERR-INVALID-PARAMETERS)
        (map-set project-registry
            { project-id: new-project-id }
            {
                project-owner: creator,
                project-name: name,
                project-details: description,
                total-budget: budget,
                current-status: active-project-status,
                creation-height: block-height,
                team-members: (list)
            }
        )
        (ok new-project-id)
    )
)

(define-public (add-team-member (project-id uint) (new-member principal))
    (let ((owner tx-sender))
        (asserts! (validate-input-parameters none none none (some project-id) 
                                            none none (some new-member) none)
                 ERR-INVALID-PARAMETERS)
        (match (map-get? project-registry { project-id: project-id })
            project-data
                (begin
                    (asserts! (is-eq (get project-owner project-data) owner)
                             ERR-UNAUTHORIZED-ACCESS)
                    (asserts! (is-none (index-of (get team-members project-data) new-member))
                             ERR-MEMBER-ALREADY-EXISTS)
                    (asserts! (< (len (get team-members project-data)) maximum-team-members)
                             ERR-PROJECT-TEAM-FULL)
                    (let ((updated-members (unwrap! (as-max-len? 
                                                   (append (get team-members project-data) new-member) 
                                                   u20) 
                                                  ERR-PROJECT-TEAM-FULL)))
                        (map-set project-registry
                            { project-id: project-id }
                            (merge project-data { team-members: updated-members })
                        )
                        (ok true)
                    )
                )
            ERR-PROJECT-NOT-FOUND
        )
    )
)

;; Task management system
(define-public (assign-task (project-id uint) (name (string-ascii 50)) (description (string-ascii 500)) (worker principal) (deadline uint) (payment uint))
    (let ((owner tx-sender))
        (asserts! (validate-input-parameters (some name) (some description) 
                                            (some payment) (some project-id) 
                                            none none (some worker) none)
                 ERR-INVALID-PARAMETERS)
        (asserts! (> deadline block-height) ERR-INVALID-PARAMETERS)
        (match (map-get? project-registry { project-id: project-id })
            project-data
                (begin
                    (asserts! (is-eq (get project-owner project-data) owner)
                             ERR-UNAUTHORIZED-ACCESS)
                    (asserts! (validate-task-assignment project-data 
                                                       name 
                                                       description 
                                                       worker 
                                                       deadline 
                                                       payment)
                             ERR-INVALID-PARAMETERS)
                    (match (get-next-task-id project-id)
                        new-task-id
                            (begin
                                (map-set task-registry
                                    { parent-project-id: project-id, task-id: new-task-id }
                                    {
                                        assigned-worker: worker,
                                        task-name: name,
                                        task-description: description,
                                        deadline-height: deadline,
                                        payment-amount: payment,
                                        task-status: pending-task-status,
                                        creation-height: block-height
                                    }
                                )
                                (ok new-task-id)
                            )
                        error ERR-PROJECT-NOT-FOUND
                    )
                )
            ERR-PROJECT-NOT-FOUND
        )
    )
)

(define-public (update-task-status (project-id uint) (task-id uint) (new-status (string-ascii 20)))
    (let ((user tx-sender))
        (asserts! (validate-input-parameters none none none (some project-id) 
                                            (some task-id) (some new-status) none none)
                 ERR-INVALID-PARAMETERS)
        (match (map-get? project-registry { project-id: project-id })
            project-data
                (match (map-get? task-registry { parent-project-id: project-id, task-id: task-id })
                    task-data
                        (begin
                            (asserts! (or (is-eq (get project-owner project-data) user) 
                                         (is-eq (get assigned-worker task-data) user))
                                     ERR-UNAUTHORIZED-ACCESS)
                            (map-set task-registry
                                { parent-project-id: project-id, task-id: task-id }
                                (merge task-data { task-status: new-status })
                            )
                            (ok true)
                        )
                    ERR-TASK-NOT-FOUND
                )
            ERR-PROJECT-NOT-FOUND
        )
    )
)

(define-public (complete-task-and-pay (project-id uint) (task-id uint))
    (let ((worker tx-sender))
        (asserts! (validate-input-parameters none none none (some project-id) 
                                            (some task-id) none none none)
                 ERR-INVALID-PARAMETERS)
        (match (map-get? project-registry { project-id: project-id })
            project-data
                (match (map-get? task-registry { parent-project-id: project-id, task-id: task-id })
                    task-data
                        (begin
                            (asserts! (is-eq (get assigned-worker task-data) worker)
                                     ERR-UNAUTHORIZED-ACCESS)
                            (asserts! (is-eq (get task-status task-data) pending-task-status)
                                     ERR-INVALID-STATUS-CHANGE)
                            (try! (stx-transfer? (get payment-amount task-data) 
                                               (get project-owner project-data) 
                                               worker))
                            (map-set task-registry
                                { parent-project-id: project-id, task-id: task-id }
                                (merge task-data { task-status: completed-task-status })
                            )
                            (update-worker-stats worker (get payment-amount task-data))
                            (ok true)
                        )
                    ERR-TASK-NOT-FOUND
                )
            ERR-PROJECT-NOT-FOUND
        )
    )
)

;; Reputation management system
(define-private (update-worker-stats (worker principal) (earned-amount uint))
    (let ((current-stats (default-to
            { completed-tasks: u0, total-earned: u0, average-rating: u0, rating-count: u0 }
            (map-get? worker-profiles { worker-address: worker })
        )))
        (map-set worker-profiles
            { worker-address: worker }
            {
                completed-tasks: (+ (get completed-tasks current-stats) u1),
                total-earned: (+ (get total-earned current-stats) earned-amount),
                average-rating: (get average-rating current-stats),
                rating-count: (get rating-count current-stats)
            }
        )
    )
)

(define-public (rate-worker (worker principal) (rating uint))
    (begin
        (asserts! (validate-input-parameters none none none none none none 
                                            (some worker) (some rating))
                 ERR-INVALID-PARAMETERS)
        (let ((current-stats (default-to
                { completed-tasks: u0, total-earned: u0, average-rating: u0, rating-count: u0 }
                (map-get? worker-profiles { worker-address: worker })
            )))
            (map-set worker-profiles
                { worker-address: worker }
                {
                    completed-tasks: (get completed-tasks current-stats),
                    total-earned: (get total-earned current-stats),
                    average-rating: (/ (+ (* (get average-rating current-stats) 
                                           (get rating-count current-stats)) 
                                         rating) 
                                      (+ (get rating-count current-stats) u1)),
                    rating-count: (+ (get rating-count current-stats) u1)
                }
            )
            (ok true)
        )
    )
)

;; Data retrieval functions
(define-read-only (get-project-info (project-id uint))
    (begin
        (asserts! (validate-input-parameters none none none (some project-id) 
                                            none none none none) 
                 none)
        (map-get? project-registry { project-id: project-id })
    )
)

(define-read-only (get-task-info (project-id uint) (task-id uint))
    (begin
        (asserts! (validate-input-parameters none none none (some project-id) 
                                            (some task-id) none none none)
                 none)
        (map-get? task-registry { parent-project-id: project-id, task-id: task-id })
    )
)

(define-read-only (get-worker-stats (worker principal))
    (map-get? worker-profiles { worker-address: worker })
)

(define-read-only (check-project-access (project-id uint) (user principal))
    (begin
        (asserts! (validate-input-parameters none none none (some project-id) 
                                            none none (some user) none)
                 false)
        (is-project-member project-id user)
    )
)

(define-read-only (check-project-ownership (project-id uint) (user principal))
    (begin
        (asserts! (validate-input-parameters none none none (some project-id) 
                                            none none (some user) none)
                 false)
        (is-project-owner project-id user)
    )
)