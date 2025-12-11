#!/usr/bin/env python3
"""
Semantic Search API Test Suite
Advanced testing with assertions and validation
"""

import requests
import json
import sys
from typing import Dict, List, Any
from datetime import datetime

# Configuration
API_URL = "http://localhost:3000/api/v1/semantic_search"
API_KEY = "your-api-key-here"  # Replace with actual API key

class Colors:
    GREEN = '\033[92m'
    RED = '\033[91m'
    YELLOW = '\033[93m'
    BLUE = '\033[94m'
    RESET = '\033[0m'
    BOLD = '\033[1m'

def print_header(text: str):
    print(f"\n{Colors.BOLD}{Colors.BLUE}{'='*60}{Colors.RESET}")
    print(f"{Colors.BOLD}{Colors.BLUE}{text}{Colors.RESET}")
    print(f"{Colors.BOLD}{Colors.BLUE}{'='*60}{Colors.RESET}\n")

def print_test(number: int, name: str):
    print(f"{Colors.BOLD}Test {number}: {name}{Colors.RESET}")
    print("-" * 60)

def print_success(message: str):
    print(f"{Colors.GREEN}✓ {message}{Colors.RESET}")

def print_error(message: str):
    print(f"{Colors.RED}✗ {message}{Colors.RESET}")

def print_warning(message: str):
    print(f"{Colors.YELLOW}⚠ {message}{Colors.RESET}")

def make_request(items: List[Dict[str, Any]], api_key: str = API_KEY) -> Dict:
    """Make API request and return response"""
    headers = {
        "Content-Type": "application/json",
        "X-API-Key": api_key
    }
    
    payload = {"items": items}
    
    try:
        response = requests.post(API_URL, headers=headers, json=payload, timeout=30)
        return {
            "status_code": response.status_code,
            "data": response.json() if response.status_code == 200 else None,
            "error": response.text if response.status_code != 200 else None
        }
    except Exception as e:
        return {
            "status_code": 0,
            "data": None,
            "error": str(e)
        }

def validate_response(response: Dict, expected_status: int = 200) -> bool:
    """Validate response structure"""
    if response["status_code"] != expected_status:
        print_error(f"Expected status {expected_status}, got {response['status_code']}")
        return False
    
    if expected_status == 200:
        data = response["data"]
        if not data or "results" not in data:
            print_error("Missing 'results' in response")
            return False
        
        for result in data["results"]:
            if "match" not in result:
                print_error("Missing 'match' in result")
                return False
            
            match = result["match"]
            if match and "industry" not in match:
                print_error("Missing 'industry' in match")
                return False
    
    return True

def run_tests():
    """Run complete test suite"""
    print_header("Semantic Search API Test Suite")
    
    passed = 0
    failed = 0
    total = 0
    
    # Test 1: Car Rental
    total += 1
    print_test(1, "Car Rental Request")
    response = make_request([{
        "question": "Ich brauche ein Auto für 3 Tage in Berlin",
        "answers": ["Abholung morgen, Rückgabe am Freitag"]
    }])
    
    if validate_response(response):
        result = response["data"]["results"][0]
        if result.get("match"):
            industry = result["match"]["industry"]["name"]
            score = result["match"]["score"]
            print_success(f"Matched: {industry} (score: {score})")
            passed += 1
        else:
            print_warning("No match found")
            passed += 1
    else:
        print_error("Validation failed")
        failed += 1
    
    print(f"Response: {json.dumps(response['data'], indent=2)}\n")
    
    # Test 2: Interior Painting
    total += 1
    print_test(2, "Interior Painting Request")
    response = make_request([{
        "question": "Wohnung innen streichen lassen",
        "answers": ["Ca. 120qm, Wohnzimmer und Küche"]
    }])
    
    if validate_response(response):
        result = response["data"]["results"][0]
        if result.get("match"):
            industry = result["match"]["industry"]["name"]
            score = result["match"]["score"]
            print_success(f"Matched: {industry} (score: {score})")
            passed += 1
        else:
            print_warning("No match found")
            passed += 1
    else:
        print_error("Validation failed")
        failed += 1
    
    print(f"Response: {json.dumps(response['data'], indent=2)}\n")
    
    # Test 3: Window Installation
    total += 1
    print_test(3, "Window & Door Installation")
    response = make_request([{
        "question": "Neue Fenster und Türen einbauen",
        "answers": ["Holzfenster, 5 Stück, Altbau"]
    }])
    
    if validate_response(response):
        result = response["data"]["results"][0]
        if result.get("match"):
            industry = result["match"]["industry"]["name"]
            score = result["match"]["score"]
            print_success(f"Matched: {industry} (score: {score})")
            if score >= 0.8:
                print_success("High confidence match!")
            passed += 1
        else:
            print_warning("No match found")
            passed += 1
    else:
        print_error("Validation failed")
        failed += 1
    
    print(f"Response: {json.dumps(response['data'], indent=2)}\n")
    
    # Test 4: Batch Request (Multiple Items)
    total += 1
    print_test(4, "Batch Request (3 items)")
    response = make_request([
        {"question": "Küche renovieren", "answers": ["Neue Fliesen und Elektroarbeiten"]},
        {"question": "Garten anlegen", "answers": ["Rasen säen, Bäume pflanzen"]},
        {"question": "Heizung reparieren", "answers": ["Gasheizung macht komische Geräusche"]}
    ])
    
    if validate_response(response):
        results = response["data"]["results"]
        print_success(f"Processed {len(results)} items")
        for idx, result in enumerate(results, 1):
            if result.get("match"):
                industry = result["match"]["industry"]["name"]
                score = result["match"]["score"]
                print_success(f"  Item {idx}: {industry} (score: {score})")
        passed += 1
    else:
        print_error("Validation failed")
        failed += 1
    
    print(f"Response: {json.dumps(response['data'], indent=2)}\n")
    
    # Test 5: Ambiguous Request
    total += 1
    print_test(5, "Ambiguous Request (Low Confidence)")
    response = make_request([{
        "question": "Ich brauche Hilfe",
        "answers": ["Schnell bitte"]
    }])
    
    if validate_response(response):
        result = response["data"]["results"][0]
        if result.get("match"):
            score = result["match"]["score"]
            if score < 0.7:
                print_warning(f"Low confidence match (score: {score})")
            else:
                print_success(f"Match found (score: {score})")
        else:
            print_warning("No match found (expected for ambiguous input)")
        passed += 1
    else:
        print_error("Validation failed")
        failed += 1
    
    print(f"Response: {json.dumps(response['data'], indent=2)}\n")
    
    # Test 6: Edge Case - Empty Answers
    total += 1
    print_test(6, "Edge Case - Empty Answers")
    response = make_request([{
        "question": "Umzug organisieren",
        "answers": []
    }])
    
    if validate_response(response):
        print_success("Request processed successfully")
        passed += 1
    else:
        print_error("Validation failed")
        failed += 1
    
    print(f"Response: {json.dumps(response['data'], indent=2)}\n")
    
    # Test 7: Error Case - Invalid API Key
    total += 1
    print_test(7, "Error Case - Invalid API Key")
    response = make_request([{
        "question": "Test",
        "answers": ["Test"]
    }], api_key="invalid-key")
    
    if response["status_code"] in [401, 403]:
        print_success("Correctly rejected invalid API key")
        passed += 1
    else:
        print_error(f"Expected 401/403, got {response['status_code']}")
        failed += 1
    
    print(f"Response: {response.get('error', 'N/A')}\n")
    
    # Test 8: Performance Test
    total += 1
    print_test(8, "Performance Test (Response Time)")
    start_time = datetime.now()
    response = make_request([{
        "question": "Badezimmer sanieren",
        "answers": ["Komplett neu"]
    }])
    end_time = datetime.now()
    duration = (end_time - start_time).total_seconds()
    
    if validate_response(response):
        if duration < 5.0:
            print_success(f"Response time: {duration:.2f}s (Good)")
            passed += 1
        elif duration < 10.0:
            print_warning(f"Response time: {duration:.2f}s (Acceptable)")
            passed += 1
        else:
            print_error(f"Response time: {duration:.2f}s (Too slow)")
            failed += 1
    else:
        print_error("Validation failed")
        failed += 1
    
    # Summary
    print_header("Test Summary")
    print(f"Total Tests: {total}")
    print(f"{Colors.GREEN}Passed: {passed}{Colors.RESET}")
    print(f"{Colors.RED}Failed: {failed}{Colors.RESET}")
    print(f"Success Rate: {(passed/total)*100:.1f}%\n")
    
    return failed == 0

if __name__ == "__main__":
    success = run_tests()
    sys.exit(0 if success else 1)
