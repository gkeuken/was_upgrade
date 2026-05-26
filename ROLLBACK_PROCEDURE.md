# WebSphere Java 21 Upgrade Rollback Procedure

## Overview
This document provides step-by-step instructions for rolling back from Java 21 to Java 8 if issues occur during or after the upgrade.

## When to Rollback

Consider rollback if:
- WebSphere server fails to start after upgrade
- Critical applications fail to function
- Severe performance degradation occurs
- Security vulnerabilities are exposed
- Data corruption is detected
- Unresolvable compatibility issues arise

## Prerequisites

Before executing rollback:
1. Ensure backup was completed successfully (verify BACKUP_WAS_CONFIG.jcl output)
2. Document all issues encountered
3. Notify stakeholders of rollback decision
4. Have backup location path ready
5. Ensure Java 8 installation is still intact

## Rollback Steps

### Step 1: Stop WebSphere Server

```bash
cd /usr/lpp/websphere/AppServer/bin
./stopServer.sh server1

# Verify server is stopped
./serverStatus.sh -all
```

**Expected Result**: Server status shows STOPPED

### Step 2: Verify Backup Location

```bash
# Find your backup directory
ls -la /backup/websphere/

# Verify backup contents
BACKUP_DIR="/backup/websphere/java_upgrade_YYYYMMDD_HHMMSS"
ls -la ${BACKUP_DIR}

# Should contain:
# - was_config.tar.gz
# - was_bin.tar.gz
# - was_properties.tar.gz
# - java8_config.txt
# - BACKUP_SUMMARY.txt
```

### Step 3: Restore Java 8 Configuration

#### 3.1 Update setupCmdLine.sh

```bash
PROFILE_ROOT="/usr/lpp/websphere/AppServer/profiles/default"

# Backup current (Java 21) setupCmdLine.sh
cp ${PROFILE_ROOT}/bin/setupCmdLine.sh \
   ${PROFILE_ROOT}/bin/setupCmdLine.sh.java21.bak

# Extract Java 8 configuration from backup
cd ${BACKUP_DIR}
tar -xzf was_bin.tar.gz -C /tmp

# Restore Java 8 setupCmdLine.sh
cp /tmp/bin/setupCmdLine.sh ${PROFILE_ROOT}/bin/setupCmdLine.sh

# Verify Java 8 path is restored
grep JAVA_HOME ${PROFILE_ROOT}/bin/setupCmdLine.sh
```

**Expected Output**: Should show Java 8 path (e.g., /usr/lpp/java/J8.0_64)

#### 3.2 Restore WebSphere Configuration

```bash
# Restore configuration files
cd ${BACKUP_DIR}
tar -xzf was_config.tar.gz -C ${PROFILE_ROOT}

# Restore properties
tar -xzf was_properties.tar.gz -C ${PROFILE_ROOT}

# Verify restoration
ls -la ${PROFILE_ROOT}/config
```

### Step 4: Restore JVM Arguments (if using wsadmin)

If you used wsadmin to update configuration:

```bash
cd /usr/lpp/websphere/AppServer/bin

# Start wsadmin
./wsadmin.sh -lang jython
```

In wsadmin console:

```python
# Get JVM configuration
jvm = AdminConfig.list('JavaVirtualMachine', 
                       AdminConfig.getid('/Node:your_node_name/Server:server1/'))

# Restore Java 8 home
AdminConfig.modify(jvm, [['javaHome', '/usr/lpp/java/J8.0_64']])

# Restore Java 8 JVM arguments (remove Java 21 specific args)
# Example - adjust based on your original configuration:
java8_args = '-Xms512m -Xmx2048m -XX:+UseParallelGC'
AdminConfig.modify(jvm, [['genericJvmArguments', java8_args]])

# Save configuration
AdminConfig.save()

# Exit wsadmin
quit()
```

### Step 5: Verify Java 8 Environment

```bash
# Check JAVA_HOME
echo $JAVA_HOME

# If not set, set it manually
export JAVA_HOME=/usr/lpp/java/J8.0_64

# Verify Java version
${JAVA_HOME}/bin/java -version

# Should show Java 8 (e.g., 1.8.0_xxx)
```

### Step 6: Restore Applications (if needed)

```bash
# If applications were affected, restore from backup
cd ${BACKUP_DIR}
tar -xzf was_apps.tar.gz -C ${PROFILE_ROOT}

# Verify applications
ls -la ${PROFILE_ROOT}/installedApps
```

### Step 7: Restore Security Configuration

```bash
# Restore Java security files
if [ -f "${BACKUP_DIR}/java.security.bak" ]; then
    cp ${BACKUP_DIR}/java.security.bak \
       ${JAVA_HOME}/jre/lib/security/java.security
fi

if [ -f "${BACKUP_DIR}/cacerts.bak" ]; then
    cp ${BACKUP_DIR}/cacerts.bak \
       ${JAVA_HOME}/jre/lib/security/cacerts
fi

# Restore WebSphere security.xml if needed
if [ -f "${BACKUP_DIR}/security.xml" ]; then
    # Find and restore to appropriate location
    find ${PROFILE_ROOT}/config/cells -name "security.xml" \
         -exec cp ${BACKUP_DIR}/security.xml {} \;
fi
```

### Step 8: Start WebSphere Server

```bash
cd /usr/lpp/websphere/AppServer/bin
./startServer.sh server1

# Monitor startup
tail -f ${PROFILE_ROOT}/logs/server1/SystemOut.log
```

**Watch for**:
- Server startup messages
- Java version confirmation (should be Java 8)
- Application deployment messages
- No critical errors

### Step 9: Verify Rollback Success

Run validation checks:

```bash
# 1. Check Java version
${JAVA_HOME}/bin/java -version

# 2. Check server status
./serverStatus.sh -all

# 3. Check applications
ls -la ${PROFILE_ROOT}/installedApps

# 4. Test application access
# Access admin console: https://hostname:9043/ibm/console
# Test application URLs

# 5. Review logs
tail -100 ${PROFILE_ROOT}/logs/server1/SystemOut.log | grep -i error
```

### Step 10: Post-Rollback Validation

Complete these checks:

1. **Admin Console Access**
   - URL: https://hostname:9043/ibm/console
   - Verify login works
   - Check server status in console

2. **Application Testing**
   - Test critical application functions
   - Verify database connections
   - Check web services
   - Test user authentication

3. **Performance Check**
   - Monitor CPU usage
   - Check memory consumption
   - Review response times
   - Verify no performance issues

4. **Log Review**
   - Check for errors in SystemOut.log
   - Review SystemErr.log
   - Check application logs
   - Verify no warnings about Java version

## Rollback Verification Checklist

- [ ] WebSphere server started successfully
- [ ] Java version shows Java 8
- [ ] Admin console accessible
- [ ] All applications deployed
- [ ] Critical applications functional
- [ ] No errors in SystemOut.log
- [ ] Database connections working
- [ ] Web services responding
- [ ] Performance acceptable
- [ ] Security configuration intact

## Common Rollback Issues

### Issue 1: Server Won't Start After Rollback

**Symptoms**: Server fails to start, errors in logs

**Solution**:
```bash
# Check for port conflicts
netstat -an | grep LISTEN

# Verify Java 8 path
ls -la ${JAVA_HOME}/bin/java

# Check file permissions
chmod -R 755 ${PROFILE_ROOT}/bin
```

### Issue 2: Applications Not Loading

**Symptoms**: Applications show as stopped or not deployed

**Solution**:
```bash
# Re-extract applications from backup
cd ${BACKUP_DIR}
tar -xzf was_apps.tar.gz -C ${PROFILE_ROOT}

# Restart server
./stopServer.sh server1
./startServer.sh server1
```

### Issue 3: Configuration Mismatch

**Symptoms**: Server starts but behaves incorrectly

**Solution**:
```bash
# Verify all configuration files restored
diff ${BACKUP_DIR}/java8_config.txt ${PROFILE_ROOT}/bin/setupCmdLine.sh

# Re-extract configuration if needed
cd ${BACKUP_DIR}
tar -xzf was_config.tar.gz -C ${PROFILE_ROOT}
```

### Issue 4: Security/SSL Issues

**Symptoms**: SSL handshake failures, certificate errors

**Solution**:
```bash
# Restore security files
cp ${BACKUP_DIR}/java.security.bak \
   ${JAVA_HOME}/jre/lib/security/java.security

cp ${BACKUP_DIR}/cacerts.bak \
   ${JAVA_HOME}/jre/lib/security/cacerts

# Restart server
./stopServer.sh server1
./startServer.sh server1
```

## Post-Rollback Actions

1. **Document Issues**
   - Record all problems encountered during upgrade
   - Document why rollback was necessary
   - Note any data or configuration issues

2. **Notify Stakeholders**
   - Inform management of rollback
   - Update change management system
   - Communicate timeline for retry

3. **Root Cause Analysis**
   - Analyze what went wrong
   - Review compatibility issues
   - Check for missing prerequisites
   - Identify gaps in testing

4. **Plan for Retry**
   - Address identified issues
   - Update upgrade procedure
   - Enhance testing in non-production
   - Schedule new upgrade window

## Emergency Contacts

- **WebSphere Support**: [Contact Info]
- **Java Support**: [Contact Info]
- **z/OS Systems Programming**: [Contact Info]
- **Application Teams**: [Contact Info]
- **Management**: [Contact Info]

## Rollback Timeline

| Step | Estimated Time | Critical? |
|------|---------------|-----------|
| Stop Server | 5 minutes | Yes |
| Verify Backup | 5 minutes | Yes |
| Restore Configuration | 15 minutes | Yes |
| Restore JVM Settings | 10 minutes | Yes |
| Verify Environment | 10 minutes | Yes |
| Start Server | 10 minutes | Yes |
| Validation | 30 minutes | Yes |
| **Total** | **~90 minutes** | |

## Success Criteria

Rollback is successful when:
- ✓ Server starts without errors
- ✓ Java 8 version confirmed
- ✓ All applications running
- ✓ No critical errors in logs
- ✓ Performance is normal
- ✓ All functionality works as before upgrade

## Notes

- Keep Java 21 installation intact for future retry
- Document all changes made during rollback
- Preserve Java 21 configuration for analysis
- Schedule post-mortem meeting
- Update upgrade documentation based on lessons learned

---

**Document Version**: 1.0  
**Last Updated**: 2026-05-26  
**Author**: Bob (AI Assistant)