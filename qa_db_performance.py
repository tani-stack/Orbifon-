import sqlite3
import time
import random
import uuid

# Connect to SQLite
conn = sqlite3.connect(':memory:')
cursor = conn.cursor()

# Create tables
cursor.execute("CREATE TABLE hubs (id TEXT PRIMARY KEY, name TEXT UNIQUE)")
cursor.execute("CREATE TABLE channels (id TEXT PRIMARY KEY, hub_id TEXT, name TEXT)")
cursor.execute("CREATE TABLE posts (id TEXT PRIMARY KEY, channel_id TEXT, author_id TEXT, content TEXT, post_type TEXT, upvotes_count INT, created_at TIMESTAMP)")

# Create the composite index
cursor.execute("CREATE INDEX idx_orbifon_posts_demo_feed ON posts (created_at DESC, upvotes_count DESC)")

# Insert 100,000 mock posts
print("Inserting 100,000 mock posts...")
start_time = time.time()
for i in range(100000):
    cursor.execute("INSERT INTO posts VALUES (?, ?, ?, ?, ?, ?, ?)",
                   (str(uuid.uuid4()), 'channel_1', 'author_1', 'Sample content', 'thread', 
                    random.randint(0, 1000), 
                    time.strftime('%Y-%m-%d %H:%M:%S', time.gmtime(time.time() - random.randint(0, 1000000)))))
conn.commit()
print(f"Insertion took {time.time() - start_time:.2f} seconds.")

# Test query performance
print("Evaluating chronological feed query latency...")
latencies = []
for _ in range(100):
    start_time = time.time()
    cursor.execute("SELECT * FROM posts ORDER BY created_at DESC, upvotes_count DESC LIMIT 20")
    cursor.fetchall()
    latencies.append(time.time() - start_time)

avg_latency = sum(latencies) / len(latencies)
print(f"Average query latency: {avg_latency * 1000:.2f} ms")

if avg_latency < 0.01:
    print("MATHEMATICAL VERIFICATION: Sub-10ms chronological operations SUCCESS.")
else:
    print("MATHEMATICAL VERIFICATION: Sub-10ms chronological operations FAILURE.")

conn.close()
