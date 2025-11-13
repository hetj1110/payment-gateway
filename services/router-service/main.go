package main

import (
	"database/sql"
	"encoding/json"
	"log"
	"net/http"
	"os"
	"time"

	_ "github.com/lib/pq"
	"github.com/google/uuid"
)

type PaymentRequest struct {
	IdempotencyKey string          `json:"idempotency_key"`
	MerchantID     string          `json:"merchant_id"`
	Amount         int64           `json:"amount"`
	Currency       string          `json:"currency"`
	PaymentMethod  json.RawMessage `json:"payment_method"`
}

type PaymentResponse struct {
	PaymentID string `json:"payment_id"`
	Status    string `json:"status"`
}

var db *sql.DB

func main() {
	pg := os.Getenv("PG_DSN")
	if pg == "" {
		pg = "host=postgres user=postgres password=postgres dbname=payments_dev sslmode=disable"
	}
	var err error
	db, err = sql.Open("postgres", pg)
	if err != nil {
		log.Fatal("db connect:", err)
	}
	// simple ping
	for i := 0; i < 10; i++ {
		if err = db.Ping(); err == nil {
			break
		}
		log.Println("waiting for db...", err)
		time.Sleep(2 * time.Second)
	}
	http.HandleFunc("/v1/payments", handlePayment)
	log.Println("router service listening on :8090")
	log.Fatal(http.ListenAndServe(":8090", nil))
}

func handlePayment(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodPost {
		http.Error(w, "method", http.StatusMethodNotAllowed)
		return
	}
	var req PaymentRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		http.Error(w, "bad json:"+err.Error(), http.StatusBadRequest)
		return
	}
	if req.IdempotencyKey == "" {
		http.Error(w, "idempotency_key required", http.StatusBadRequest)
		return
	}
	// check idempotency
	var existingID string
	err := db.QueryRow("SELECT id FROM payments WHERE idempotency_key = $1 LIMIT 1", req.IdempotencyKey).Scan(&existingID)
	if err == nil {
		// found
		resp := PaymentResponse{PaymentID: existingID, Status: "already_exists"}
		w.WriteHeader(http.StatusOK)
		json.NewEncoder(w).Encode(resp)
		return
	}

	paymentID := "pay_" + uuid.New().String()
	now := time.Now()
	paymentMethodJson := req.PaymentMethod
	_, err = db.Exec(
		`INSERT INTO payments(id, idempotency_key, merchant_id, amount_bigint, currency, payment_method, status, created_at, updated_at)
		 VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9)`,
		paymentID, req.IdempotencyKey, req.MerchantID, req.Amount, req.Currency, paymentMethodJson, "pending", now, now,
	)
	if err != nil {
		http.Error(w, "db insert:"+err.Error(), http.StatusInternalServerError)
		return
	}

	w.WriteHeader(http.StatusAccepted)
	json.NewEncoder(w).Encode(PaymentResponse{PaymentID: paymentID, Status: "accepted"})
}
