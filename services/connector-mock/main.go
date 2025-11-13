package main

import (
	"database/sql"
	"encoding/json"
	"log"
	"math/rand"
	"os"
	"time"

	_ "github.com/lib/pq"
)

type Payment struct {
	ID     string
	Amount int64
}

func main() {
	pg := os.Getenv("PG_DSN")
	if pg == "" {
		pg = "host=postgres user=postgres password=postgres dbname=payments_dev sslmode=disable"
	}
	db, err := sql.Open("postgres", pg)
	if err != nil {
		log.Fatal(err)
	}
	for {
		processPending(db)
		time.Sleep(2 * time.Second)
	}
}

func processPending(db *sql.DB) {
	rows, err := db.Query("SELECT id, amount_bigint, payment_method FROM payments WHERE status = 'pending' LIMIT 10")
	if err != nil {
		log.Println("query:", err)
		return
	}
	defer rows.Close()
	for rows.Next() {
		var id string
		var amount int64
		var pm json.RawMessage
		if err := rows.Scan(&id, &amount, &pm); err != nil {
			log.Println("scan:", err)
			continue
		}
		// simulate provider call (random success/fail)
		time.Sleep(200 * time.Millisecond)
		if rand.Intn(100) < 90 { // 90% success rate
			_, err := db.Exec("UPDATE payments SET status=$1, provider_ref=$2, updated_at=now() WHERE id=$3", "succeeded", "mock_provider_"+id, id)
			if err != nil {
				log.Println("update success:", err)
			} else {
				log.Println("payment succeeded:", id)
			}
		} else {
			_, err := db.Exec("UPDATE payments SET status=$1, provider_ref=$2, updated_at=now() WHERE id=$3", "failed", "mock_provider_"+id, id)
			if err != nil {
				log.Println("update fail:", err)
			} else {
				log.Println("payment failed:", id)
			}
		}
	}
}
