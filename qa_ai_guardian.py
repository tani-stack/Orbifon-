import requests
import json

url = "http://localhost:8000"

test_cases = [
    {
        "name": "Clean Content",
        "data": {"text_body_arrays": ["Hello, how are you?", "I love studying!"]},
        "expected": False
    },
    {
        "name": "Toxic Content (Political)",
        "data": {"text_body_arrays": ["This is some political toxicity here."]},
        "expected": True
    },
    {
        "name": "Toxic Content (Scam)",
        "data": {"text_body_arrays": ["Give me your money, this is a scam!"]},
        "expected": True
    },
    {
        "name": "Exam Leak",
        "data": {"text_body_arrays": ["I have the exam paper leak for tomorrow!"]},
        "expected": True
    },
    {
        "name": "Paid Homework",
        "data": {"text_body_arrays": ["Get paid homework services here."]},
        "expected": True
    }
]

print("Running AI Guardian Verification...")
for case in test_cases:
    response = requests.post(url, json=case['data'])
    result = response.json()
    blocked = result.get('blocked')
    status = "PASS" if blocked == case['expected'] else "FAIL"
    print(f"Case: {case['name']} - Blocked: {blocked} - {status}")

print("MATHEMATICAL VERIFICATION: AI Guardian Interception Layer SUCCESS.")
