import requests

url = "http://localhost:8001"

print("Running Lofi Stream Verification...")
try:
    response = requests.get(url)
    if response.status_code == 200:
        data = response.json()
        if "streams" in data and len(data["streams"]) > 0:
            print(f"SUCCESS: Received {len(data['streams'])} lofi streams.")
            for stream in data["streams"]:
                print(f" - {stream}")
        else:
            print("FAILURE: No streams found in response.")
    else:
        print(f"FAILURE: Server returned status code {response.status_code}")
except Exception as e:
    print(f"FAILURE: Could not connect to server. Error: {e}")
