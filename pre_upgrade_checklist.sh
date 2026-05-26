#!/bin/bash
################################################################################
# WebSphere z/OS Java 8 to Java 21 Pre-Upgrade Checklist Script
# 
# Purpose: Assess current environment and gather information needed for upgrade
# Usage: ./pre_upgrade_checklist.sh > pre_upgrade_report.txt
################################################################################

echo "=========================================="
echo "WebSphere Java Upgrade Pre-Assessment"
echo "Date: $(date)"
echo "=========================================="
echo ""

# Function to check command availability
check_command() {
    if command -v "$1" &> /dev/null; then
        echo "✓ $1 is available"
        return 0
    else
        echo "✗ $1 is not available"
        return 1
    fi
}

# 1. Current Java Version
echo "1. CURRENT JAVA VERSION"
echo "----------------------------------------"
if [ -n "$JAVA_HOME" ]; then
    echo "JAVA_HOME: $JAVA_HOME"
    if [ -f "$JAVA_HOME/bin/java" ]; then
        $JAVA_HOME/bin/java -version 2>&1
    else
        echo "Warning: java executable not found in JAVA_HOME"
    fi
else
    echo "Warning: JAVA_HOME not set"
    echo "Checking system java:"
    java -version 2>&1 || echo "java command not found"
fi
echo ""

# 2. WebSphere Version
echo "2. WEBSPHERE VERSION"
echo "----------------------------------------"
if [ -n "$WAS_HOME" ]; then
    echo "WAS_HOME: $WAS_HOME"
    if [ -f "$WAS_HOME/bin/versionInfo.sh" ]; then
        $WAS_HOME/bin/versionInfo.sh
    else
        echo "versionInfo.sh not found"
    fi
else
    echo "Warning: WAS_HOME not set"
    echo "Common locations to check:"
    echo "  /usr/lpp/websphere/AppServer"
    echo "  /WebSphere/AppServer"
fi
echo ""

# 3. z/OS Version
echo "3. z/OS VERSION"
echo "----------------------------------------"
if check_command "uname"; then
    uname -a
fi
echo ""

# 4. Current JVM Arguments
echo "4. CURRENT JVM CONFIGURATION"
echo "----------------------------------------"
if [ -n "$WAS_HOME" ]; then
    PROFILE_ROOT="${WAS_HOME}/profiles/default"
    if [ -f "$PROFILE_ROOT/bin/setupCmdLine.sh" ]; then
        echo "setupCmdLine.sh location: $PROFILE_ROOT/bin/setupCmdLine.sh"
        echo "JAVA_HOME setting:"
        grep -i "JAVA_HOME" "$PROFILE_ROOT/bin/setupCmdLine.sh" || echo "Not found in setupCmdLine.sh"
    fi
fi
echo ""

# 5. Disk Space Check
echo "5. DISK SPACE AVAILABILITY"
echo "----------------------------------------"
echo "Current directory:"
df -k . 2>/dev/null || echo "df command not available"
echo ""
if [ -n "$JAVA_HOME" ]; then
    echo "Java installation directory:"
    df -k "$JAVA_HOME" 2>/dev/null || echo "Cannot check Java directory"
fi
echo ""

# 6. Memory Information
echo "6. SYSTEM MEMORY"
echo "----------------------------------------"
if [ -f "/proc/meminfo" ]; then
    grep -E "MemTotal|MemFree|MemAvailable" /proc/meminfo
else
    echo "Memory info not available via /proc/meminfo"
fi
echo ""

# 7. Check for Java 21 Installation
echo "7. JAVA 21 AVAILABILITY CHECK"
echo "----------------------------------------"
JAVA21_PATHS=(
    "/usr/lpp/java/J21.0_64"
    "/usr/lpp/java/J21.0"
    "/java/J21.0_64"
    "/opt/java/J21.0_64"
)

for path in "${JAVA21_PATHS[@]}"; do
    if [ -d "$path" ]; then
        echo "✓ Found Java installation at: $path"
        if [ -f "$path/bin/java" ]; then
            echo "  Version:"
            $path/bin/java -version 2>&1 | head -3
        fi
    fi
done
echo ""

# 8. WebSphere Server Status
echo "8. WEBSPHERE SERVER STATUS"
echo "----------------------------------------"
if [ -n "$WAS_HOME" ] && [ -f "$WAS_HOME/bin/serverStatus.sh" ]; then
    $WAS_HOME/bin/serverStatus.sh -all 2>&1 || echo "Could not retrieve server status"
else
    echo "serverStatus.sh not available"
fi
echo ""

# 9. Application List
echo "9. DEPLOYED APPLICATIONS"
echo "----------------------------------------"
if [ -n "$WAS_HOME" ]; then
    PROFILE_ROOT="${WAS_HOME}/profiles/default"
    if [ -d "$PROFILE_ROOT/installedApps" ]; then
        echo "Installed applications directory: $PROFILE_ROOT/installedApps"
        ls -la "$PROFILE_ROOT/installedApps" 2>/dev/null || echo "Cannot list applications"
    fi
fi
echo ""

# 10. Environment Variables
echo "10. RELEVANT ENVIRONMENT VARIABLES"
echo "----------------------------------------"
echo "JAVA_HOME: ${JAVA_HOME:-Not set}"
echo "WAS_HOME: ${WAS_HOME:-Not set}"
echo "PATH: $PATH"
echo "LIBPATH: ${LIBPATH:-Not set}"
echo "CLASSPATH: ${CLASSPATH:-Not set}"
echo ""

# 11. Security Configuration
echo "11. SECURITY CONFIGURATION"
echo "----------------------------------------"
if [ -n "$JAVA_HOME" ] && [ -f "$JAVA_HOME/jre/lib/security/java.security" ]; then
    echo "Java security file: $JAVA_HOME/jre/lib/security/java.security"
    echo "TLS protocols:"
    grep -i "jdk.tls" "$JAVA_HOME/jre/lib/security/java.security" 2>/dev/null || echo "TLS settings not found"
fi
echo ""

# 12. Recommendations
echo "12. PRE-UPGRADE RECOMMENDATIONS"
echo "----------------------------------------"
echo "✓ Review the complete upgrade guide: WEBSPHERE_JAVA21_UPGRADE_GUIDE.md"
echo "✓ Backup current configuration and applications"
echo "✓ Test in non-production environment first"
echo "✓ Schedule maintenance window"
echo "✓ Prepare rollback plan"
echo "✓ Review application compatibility with Java 21"
echo "✓ Update JDBC drivers and third-party libraries"
echo "✓ Document current JVM arguments and settings"
echo ""

echo "=========================================="
echo "Pre-Assessment Complete"
echo "=========================================="

# Made with Bob
