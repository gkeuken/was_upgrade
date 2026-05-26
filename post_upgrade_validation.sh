#!/bin/bash
################################################################################
# WebSphere Java 21 Post-Upgrade Validation Script
# 
# Purpose: Validate WebSphere after Java 21 upgrade
# Usage: ./post_upgrade_validation.sh > validation_report.txt
################################################################################

echo "=========================================="
echo "WebSphere Java 21 Post-Upgrade Validation"
echo "Date: $(date)"
echo "=========================================="
echo ""

# Color codes for output (if terminal supports it)
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Counters
PASS_COUNT=0
FAIL_COUNT=0
WARN_COUNT=0

# Function to print test result
print_result() {
    local test_name="$1"
    local status="$2"
    local message="$3"
    
    if [ "$status" = "PASS" ]; then
        echo "✓ PASS: $test_name"
        [ -n "$message" ] && echo "  $message"
        ((PASS_COUNT++))
    elif [ "$status" = "FAIL" ]; then
        echo "✗ FAIL: $test_name"
        [ -n "$message" ] && echo "  $message"
        ((FAIL_COUNT++))
    else
        echo "⚠ WARN: $test_name"
        [ -n "$message" ] && echo "  $message"
        ((WARN_COUNT++))
    fi
    echo ""
}

# Test 1: Verify Java Version
echo "TEST 1: Java Version Verification"
echo "----------------------------------------"
if [ -n "$JAVA_HOME" ]; then
    JAVA_VERSION=$($JAVA_HOME/bin/java -version 2>&1 | head -1)
    echo "Java Version: $JAVA_VERSION"
    
    if echo "$JAVA_VERSION" | grep -q "21"; then
        print_result "Java Version" "PASS" "Java 21 detected"
    else
        print_result "Java Version" "FAIL" "Java 21 not detected. Found: $JAVA_VERSION"
    fi
else
    print_result "Java Version" "FAIL" "JAVA_HOME not set"
fi

# Test 2: WebSphere Server Status
echo "TEST 2: WebSphere Server Status"
echo "----------------------------------------"
if [ -n "$WAS_HOME" ] && [ -f "$WAS_HOME/bin/serverStatus.sh" ]; then
    SERVER_STATUS=$($WAS_HOME/bin/serverStatus.sh -all 2>&1)
    echo "$SERVER_STATUS"
    
    if echo "$SERVER_STATUS" | grep -q "STARTED"; then
        print_result "Server Status" "PASS" "WebSphere server is running"
    else
        print_result "Server Status" "FAIL" "WebSphere server is not running"
    fi
else
    print_result "Server Status" "WARN" "Cannot check server status - WAS_HOME not set or serverStatus.sh not found"
fi

# Test 3: Check SystemOut.log for Errors
echo "TEST 3: System Log Analysis"
echo "----------------------------------------"
if [ -n "$WAS_HOME" ]; then
    PROFILE_ROOT="${WAS_HOME}/profiles/default"
    LOG_FILE="${PROFILE_ROOT}/logs/server1/SystemOut.log"
    
    if [ -f "$LOG_FILE" ]; then
        echo "Analyzing: $LOG_FILE"
        
        # Check for recent errors (last 100 lines)
        ERROR_COUNT=$(tail -100 "$LOG_FILE" | grep -c "ERROR")
        EXCEPTION_COUNT=$(tail -100 "$LOG_FILE" | grep -c "Exception")
        
        echo "Recent errors found: $ERROR_COUNT"
        echo "Recent exceptions found: $EXCEPTION_COUNT"
        
        if [ $ERROR_COUNT -eq 0 ] && [ $EXCEPTION_COUNT -eq 0 ]; then
            print_result "System Logs" "PASS" "No errors or exceptions in recent logs"
        elif [ $ERROR_COUNT -lt 5 ] && [ $EXCEPTION_COUNT -lt 5 ]; then
            print_result "System Logs" "WARN" "Some errors/exceptions found - review logs"
        else
            print_result "System Logs" "FAIL" "Multiple errors/exceptions found - review logs immediately"
        fi
        
        # Show last few errors if any
        if [ $ERROR_COUNT -gt 0 ]; then
            echo "Last errors:"
            tail -100 "$LOG_FILE" | grep "ERROR" | tail -3
            echo ""
        fi
    else
        print_result "System Logs" "WARN" "Log file not found: $LOG_FILE"
    fi
else
    print_result "System Logs" "WARN" "Cannot check logs - WAS_HOME not set"
fi

# Test 4: JVM Arguments Verification
echo "TEST 4: JVM Arguments Verification"
echo "----------------------------------------"
if [ -n "$WAS_HOME" ]; then
    PROFILE_ROOT="${WAS_HOME}/profiles/default"
    SETUP_FILE="${PROFILE_ROOT}/bin/setupCmdLine.sh"
    
    if [ -f "$SETUP_FILE" ]; then
        echo "Checking JVM arguments in: $SETUP_FILE"
        
        # Check for obsolete Java 8 arguments
        if grep -q "UseConcMarkSweepGC" "$SETUP_FILE"; then
            print_result "JVM Arguments" "FAIL" "Obsolete CMS GC argument found"
        elif grep -q "MaxPermSize" "$SETUP_FILE"; then
            print_result "JVM Arguments" "FAIL" "Obsolete PermSize argument found"
        else
            print_result "JVM Arguments" "PASS" "No obsolete Java 8 arguments found"
        fi
    else
        print_result "JVM Arguments" "WARN" "Cannot check JVM arguments - setupCmdLine.sh not found"
    fi
else
    print_result "JVM Arguments" "WARN" "Cannot check JVM arguments - WAS_HOME not set"
fi

# Test 5: Memory Usage
echo "TEST 5: Memory Usage Check"
echo "----------------------------------------"
if command -v ps &> /dev/null; then
    # Find WebSphere Java processes
    WAS_PIDS=$(ps -ef | grep java | grep WebSphere | grep -v grep | awk '{print $2}')
    
    if [ -n "$WAS_PIDS" ]; then
        for PID in $WAS_PIDS; do
            echo "WebSphere Process PID: $PID"
            ps -p $PID -o pid,vsz,rss,pmem,comm 2>/dev/null || echo "Cannot get process info"
        done
        print_result "Memory Usage" "PASS" "WebSphere processes found and running"
    else
        print_result "Memory Usage" "WARN" "No WebSphere Java processes found"
    fi
else
    print_result "Memory Usage" "WARN" "ps command not available"
fi
echo ""

# Test 6: Application Deployment Status
echo "TEST 6: Application Deployment Status"
echo "----------------------------------------"
if [ -n "$WAS_HOME" ]; then
    PROFILE_ROOT="${WAS_HOME}/profiles/default"
    APPS_DIR="${PROFILE_ROOT}/installedApps"
    
    if [ -d "$APPS_DIR" ]; then
        APP_COUNT=$(find "$APPS_DIR" -maxdepth 2 -type d | wc -l)
        echo "Applications directory: $APPS_DIR"
        echo "Application count: $APP_COUNT"
        
        if [ $APP_COUNT -gt 0 ]; then
            print_result "Applications" "PASS" "Applications found in installedApps"
            echo "Applications:"
            ls -1 "$APPS_DIR" 2>/dev/null | head -10
        else
            print_result "Applications" "WARN" "No applications found"
        fi
    else
        print_result "Applications" "WARN" "Applications directory not found"
    fi
else
    print_result "Applications" "WARN" "Cannot check applications - WAS_HOME not set"
fi
echo ""

# Test 7: Port Availability
echo "TEST 7: Port Availability Check"
echo "----------------------------------------"
if command -v netstat &> /dev/null; then
    # Common WebSphere ports
    PORTS=(9060 9080 9443)
    
    for PORT in "${PORTS[@]}"; do
        if netstat -an 2>/dev/null | grep -q ":$PORT.*LISTEN"; then
            echo "✓ Port $PORT is listening"
        else
            echo "✗ Port $PORT is not listening"
        fi
    done
    print_result "Port Check" "PASS" "Port check completed"
else
    print_result "Port Check" "WARN" "netstat command not available"
fi
echo ""

# Test 8: Garbage Collection Check
echo "TEST 8: Garbage Collection Verification"
echo "----------------------------------------"
if [ -n "$WAS_HOME" ]; then
    PROFILE_ROOT="${WAS_HOME}/profiles/default"
    GC_LOG="${PROFILE_ROOT}/logs/server1/gc.log"
    
    if [ -f "$GC_LOG" ]; then
        echo "GC log found: $GC_LOG"
        
        # Check if GC is working
        GC_ENTRIES=$(tail -50 "$GC_LOG" | grep -c "GC")
        
        if [ $GC_ENTRIES -gt 0 ]; then
            print_result "Garbage Collection" "PASS" "GC is active ($GC_ENTRIES recent entries)"
            
            # Show GC summary
            echo "Recent GC activity:"
            tail -10 "$GC_LOG"
        else
            print_result "Garbage Collection" "WARN" "No recent GC activity found"
        fi
    else
        print_result "Garbage Collection" "WARN" "GC log not found (may not be enabled)"
    fi
else
    print_result "Garbage Collection" "WARN" "Cannot check GC - WAS_HOME not set"
fi
echo ""

# Test 9: SSL/TLS Configuration
echo "TEST 9: SSL/TLS Configuration"
echo "----------------------------------------"
if [ -n "$JAVA_HOME" ]; then
    SECURITY_FILE="${JAVA_HOME}/conf/security/java.security"
    
    if [ -f "$SECURITY_FILE" ]; then
        echo "Security file: $SECURITY_FILE"
        
        # Check TLS protocols
        TLS_PROTOCOLS=$(grep "jdk.tls.disabledAlgorithms" "$SECURITY_FILE" 2>/dev/null)
        
        if [ -n "$TLS_PROTOCOLS" ]; then
            echo "TLS Configuration:"
            echo "$TLS_PROTOCOLS"
            print_result "SSL/TLS" "PASS" "TLS configuration found"
        else
            print_result "SSL/TLS" "WARN" "TLS configuration not found in java.security"
        fi
    else
        print_result "SSL/TLS" "WARN" "java.security file not found"
    fi
else
    print_result "SSL/TLS" "WARN" "Cannot check SSL/TLS - JAVA_HOME not set"
fi
echo ""

# Test 10: Module System Check
echo "TEST 10: Java Module System Check"
echo "----------------------------------------"
if [ -n "$JAVA_HOME" ]; then
    # Check if --add-opens arguments are needed
    if [ -n "$WAS_HOME" ]; then
        PROFILE_ROOT="${WAS_HOME}/profiles/default"
        LOG_FILE="${PROFILE_ROOT}/logs/server1/SystemOut.log"
        
        if [ -f "$LOG_FILE" ]; then
            REFLECTION_WARNINGS=$(grep -c "illegal reflective access" "$LOG_FILE" 2>/dev/null || echo "0")
            
            if [ "$REFLECTION_WARNINGS" -eq 0 ]; then
                print_result "Module System" "PASS" "No illegal reflective access warnings"
            else
                print_result "Module System" "WARN" "Found $REFLECTION_WARNINGS reflective access warnings - may need --add-opens"
            fi
        else
            print_result "Module System" "WARN" "Cannot check - log file not found"
        fi
    else
        print_result "Module System" "WARN" "Cannot check - WAS_HOME not set"
    fi
else
    print_result "Module System" "WARN" "Cannot check - JAVA_HOME not set"
fi
echo ""

# Summary
echo "=========================================="
echo "VALIDATION SUMMARY"
echo "=========================================="
echo "Tests Passed:  $PASS_COUNT"
echo "Tests Failed:  $FAIL_COUNT"
echo "Warnings:      $WARN_COUNT"
echo ""

if [ $FAIL_COUNT -eq 0 ]; then
    echo "✓ Overall Status: SUCCESS"
    echo "Java 21 upgrade validation completed successfully"
    EXIT_CODE=0
elif [ $FAIL_COUNT -lt 3 ]; then
    echo "⚠ Overall Status: WARNING"
    echo "Some issues detected - review and address failures"
    EXIT_CODE=1
else
    echo "✗ Overall Status: FAILURE"
    echo "Multiple critical issues detected - immediate attention required"
    EXIT_CODE=2
fi

echo ""
echo "=========================================="
echo "RECOMMENDATIONS"
echo "=========================================="
echo "1. Review all FAIL and WARN items above"
echo "2. Check SystemOut.log for detailed error messages"
echo "3. Monitor application functionality"
echo "4. Review GC logs for performance issues"
echo "5. Test critical application workflows"
echo "6. Keep rollback plan ready for 24-48 hours"
echo ""

exit $EXIT_CODE

# Made with Bob
