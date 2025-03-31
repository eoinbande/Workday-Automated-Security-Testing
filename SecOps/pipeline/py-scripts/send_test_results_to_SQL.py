import sys
import os
import psycopg2
import json
from config import config
from datetime import datetime

json_file_path = sys.argv[1]

print(f"DB_NAME: {config.db_name}")
print(f"DB_USER: {config.db_user}")
print(f"DB_HOST: {config.db_host}")
print(f"DB_PORT: {config.db_port}")

try:
    conn = psycopg2.connect(
        dbname=config.db_name,
        user=config.db_user,
        password=config.db_password,
        host=config.db_host,
        port=config.db_port
    )
    print("✅ Connected to PostgreSQL")
except psycopg2.OperationalError as e:
    print(f"❌ Database connection failed: {e}")
    exit(1)

cursor = conn.cursor()

if not os.path.exists(json_file_path):
    print(f"❌ JSON file not found: {json_file_path}")
    exit(1)

with open(json_file_path, "r", encoding="utf-8") as file:
    json_data = json.load(file)

print("📄 JSON Data Preview:", json_data[:1])
print("🔍 Loaded JSON Data Type:", type(json_data))

if not isinstance(json_data, list):
    print("❌ JSON data is not a list. Expected a list of test results.")
    exit(1)

insert_results_query = """
INSERT INTO security_test_results (
    commit_hash, timestamp, repository, branch, runner, "projectId",
    test_name, test_type, test_category, status, duration, vulnerability_found
) VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
ON CONFLICT (commit_hash) DO NOTHING;
"""

insert_assertions_query = """
INSERT INTO assertions (
    commit_hash, name, status, expected, actual, risk, confidence, message
) VALUES (%s, %s, %s, %s, %s, %s, %s, %s);
"""

check_project_exists_query = """SELECT id FROM "Project" WHERE id = %s;"""
insert_project_query = """INSERT INTO "Project" (id, name) VALUES (%s, %s);"""

for test_entry in json_data:
    metadata = test_entry.get("metadata", {})
    test_info = test_entry.get("testInfo", {})
    results = test_entry.get("results", {})

    timestamp = metadata.get("timestamp", datetime.now().isoformat())
    repository = metadata.get("repository", "unknown")
    branch = metadata.get("branch", "unknown")
    commit_hash = metadata.get("commitHash", "unknown")
    runner = metadata.get("runner", "unknown")
    project_id_raw = metadata.get("projectId", None)

    try:
        project_id = int(project_id_raw) if project_id_raw is not None else None
        if project_id is not None:
            cursor.execute(check_project_exists_query, (project_id,))
            project_exists = cursor.fetchone() is not None
            if not project_exists and str(project_id) != repository:
                print(f"⚠️ Project ID {project_id} not found. Creating new entry in Project table.")
                try:
                    project_name = repository
                    cursor.execute(insert_project_query, (project_id, project_name))
                except Exception as e:
                    print(f"❌ Failed to create Project ID {project_id}: {e}")
                    project_id = None
    except (ValueError, TypeError):
        project_id = None

    test_name = test_info.get("name", "unknown")
    test_type = test_info.get("type", "unknown")
    test_category = test_info.get("category", "unknown")
    status = results.get("status", "unknown")
    duration = results.get("duration", 0)
    vulnerability_found = results.get("vulnerabilityFound", False)

    try:
        cursor.execute(insert_results_query, (
            commit_hash, timestamp, repository, branch, runner, project_id,
            test_name, test_type, test_category, status, duration, vulnerability_found
        ))
        inserted_result = cursor.rowcount > 0
    except Exception as e:
        print(f"❌ Failed to insert test result for {commit_hash}: {e}")
        conn.rollback()
        continue

    if inserted_result:
        assertions = results.get("assertions", [])
        for assertion in assertions:
            assertion_name = assertion.get("name", "unknown")
            assertion_status = assertion.get("status", "unknown")
            expected = assertion.get("expected", "")
            actual = assertion.get("actual", "")
            risk = assertion.get("risk", "NA")
            confidence = assertion.get("confidence", "NA")
            message = assertion.get("message", "")

            try:
                cursor.execute(insert_assertions_query, (
                    commit_hash, assertion_name, assertion_status,
                    expected, actual, risk, confidence, message
                ))
            except Exception as e:
                print(f"❌ Failed to insert assertion for {commit_hash}: {e}")
                conn.rollback()
                continue

conn.commit()
cursor.close()
conn.close()

print("✅ Security test results successfully stored in PostgreSQL!")
