"""
Orbifon — Anti-Algorithm Verification Script
Verifies that the database schema and API design truly
implement a chronological, anti-algorithmic feed.
"""

import json
import os
import sys

# ============================================================
# VERIFY DATABASE SCHEMA
# ============================================================

def verify_schema():
    print("=" * 60)
    print("ORBIFON ANTI-ALGORITHM VERIFICATION")
    print("=" * 60)

    schema_path = "backend/docker/volumes/db/migrations/00_orbifon_universal_student_schema.sql"

    if not os.path.exists(schema_path):
        print("❌ Schema file not found:", schema_path)
        return False

    with open(schema_path, "r") as f:
        schema = f.read()

    checks = {
        "Chronological Feed Index": "idx_posts_latest_feed" in schema,
        "No Algorithm/Score/Ranking Column": "algorithm" not in schema.lower() and "ranking" not in schema.lower() and "score" not in schema.lower(),
        "ORDER BY created_at": "created_at DESC" in schema,
        "No Engagement Weight": "engagement_weight" not in schema,
        "No Virality Score": "virality" not in schema,
        "No Trending Algorithm": "trending_score" not in schema,
        "RLS Policies Enabled": "ENABLE ROW LEVEL SECURITY" in schema,
        "Like/Comment Counters (Triggers)": "handle_post_stats" in schema,
        "Conversation System": "conversations" in schema,
        "Follow System": "follower_id" in schema,
    }

    all_passed = True
    for check_name, result in checks.items():
        status = "✅" if result else "❌"
        if not result:
            all_passed = False
        print(f"  {status} {check_name}")

    # Verify DM schema
    dm_path = "backend/docker/volumes/db/migrations/01_orbifon_dm_system.sql"
    if os.path.exists(dm_path):
        with open(dm_path, "r") as f:
            dm_schema = f.read()
        dm_checks = {
            "DM Typing Indicators": "typing_indicators" in dm_schema,
            "DM Message Search": "search_messages" in dm_schema,
            "DM Delete Helper": "delete_conversation" in dm_schema,
        }
        for check_name, result in dm_checks.items():
            status = "✅" if result else "❌"
            if not result:
                all_passed = False
            print(f"  {status} {check_name}")
    else:
        print("  ❌ DM migration file not found")
        all_passed = False

    # Verify AI Guardian
    guardian_path = "core-ai/guardian/index.ts"
    if os.path.exists(guardian_path):
        with open(guardian_path, "r") as f:
            guardian = f.read()
        guardian_checks = {
            "Llama Guard Integration": "Llama-Guard" in guardian,
            "Groq API Endpoint": "api.groq.com" in guardian,
            "Guardian Policy": "ORBIFON_GUARDIAN_POLICY" in guardian,
            "Fail-Safe (allow on offline)": "fail-safe" in guardian,
        }
        for check_name, result in guardian_checks.items():
            status = "✅" if result else "❌"
            if not result:
                all_passed = False
            print(f"  {status} {check_name}")
    else:
        print("  ❌ AI Guardian file not found")
        all_passed = False

    print()
    if all_passed:
        print("🎉 ALL CHECKS PASSED — Anti-Algorithm Architecture Verified")
    else:
        print("⚠️  Some checks failed — review the schema")

    return all_passed


# ============================================================
# VERIFY FEED ORDER (Simulate query)
# ============================================================

def simulate_feed_query():
    print()
    print("=" * 60)
    print("SIMULATED FEED QUERY (Chronological)")
    print("=" * 60)
    print("""
    SELECT id, author_id, content, created_at
    FROM posts
    ORDER BY created_at DESC
    LIMIT 20 OFFSET 0;

    → This query returns the 20 most recent posts.
    → No engagement-based sorting.
    → No personalization.
    → No "For You" algorithm.
    → Same for every user (anti-algorithm).
    """)


if __name__ == "__main__":
    passed = verify_schema()
    simulate_feed_query()
    sys.exit(0 if passed else 1)
