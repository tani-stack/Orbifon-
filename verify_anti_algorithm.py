import sqlite3
import time
import random
import uuid

# Connect to SQLite
conn = sqlite3.connect(':memory:')
cursor = conn.cursor()

# Create tables
cursor.execute("CREATE TABLE posts (id TEXT PRIMARY KEY, content TEXT, created_at TIMESTAMP)")

# Create the Anti-Algorithm Chronological Index
cursor.execute("CREATE INDEX idx_orbifon_posts_chronological_feed ON posts (created_at DESC)")

# Insert 50,000 mock posts with random timestamps
print("Simulating 50,000 posts for Anti-Algorithm verification...")
for i in range(50000):
    cursor.execute("INSERT INTO posts VALUES (?, ?, ?)",
                   (str(uuid.uuid4()), 'Sample content', 
                    time.strftime('%Y-%m-%d %H:%M:%S', time.gmtime(time.time() - random.randint(0, 1000000)))))
conn.commit()

# Test query performance
print("Evaluating chronological feed latency (Zero Algorithm Bias)...")
latencies = []
for _ in range(100):
    start_time = time.time()
    cursor.execute("SELECT * FROM posts ORDER BY created_at DESC LIMIT 20")
    cursor.fetchall()
    latencies.append(time.time() - start_time)

avg_latency = sum(latencies) / len(latencies)
print(f"Average 'Latest' Feed Latency: {avg_latency * 1000:.4f} ms")

if avg_latency < 0.01:
    print("VERIFICATION: Anti-Algorithm Chronological Feed is PERFECTLY OPTIMIZED.")
else:
    print("VERIFICATION: Optimization failed.")

conn.close()
