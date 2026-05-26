# WebSphere Java 21 Upgrade - Quick Reference Guide

## Quick Links

- **Main Guide**: [WEBSPHERE_JAVA21_UPGRADE_GUIDE.md](WEBSPHERE_JAVA21_UPGRADE_GUIDE.md)
- **Rollback Procedure**: [ROLLBACK_PROCEDURE.md](ROLLBACK_PROCEDURE.md)

## Pre-Upgrade Checklist

```bash
# 1. Run pre-upgrade assessment
chmod +x pre_upgrade_checklist.sh
./pre_upgrade_checklist.sh > pre_upgrade_report.txt

# 2. Review the report
cat pre_upgrade_report.txt

# 3. Backup current configuration
# Submit JCL: BACKUP_WAS_CONFIG.jcl
# Verify backup completed successfully
```

## Upgrade Commands (Quick Reference)

### 1. Stop WebSphere
```bash
cd /usr/lpp/websphere/AppServer/bin
./stopServer.sh server1
./serverStatus.sh -all  # Verify stopped
```

### 2. Install Java 21
```bash
cd /usr/lpp/java
pax -rvf java21-sdk.pax
chmod -R 755 J21.0_64
/usr/lpp/java/J21.0_64/bin/java -version  # Verify
```

### 3. Update Configuration (Manual)
```bash
# Edit setupCmdLine.sh
vi /usr/lpp/websphere/AppServer/profiles/default/bin/setupCmdLine.sh

# Change:
export JAVA_HOME=/usr/lpp/java/J21.0_64
```

### 4. Update Configuration (wsadmin)
```bash
cd /usr/lpp/websphere/AppServer/bin
./wsadmin.sh -lang jython -f /path/to/update_java_config.py
```

### 5. Start WebSphere
```bash
./startServer.sh server1
tail -f ../profiles/default/logs/server1/SystemOut.log
```

### 6. Validate Upgrade
```bash
chmod +x post_upgrade_validation.sh
./post_upgrade_validation.sh > validation_report.txt
cat validation_report.txt
```

## Critical JVM Arguments for Java 21

### Remove These (Java 8 specific):
```
-XX:+UseConcMarkSweepGC
-XX:MaxPermSize=256m
-XX:PermSize=128m
```

### Add These (Java 21 recommended):
```
-XX:+UseG1GC
-XX:MaxRAMPercentage=75.0
-XX:InitialRAMPercentage=50.0
--add-opens java.base/java.lang=ALL-UNNAMED
--add-opens java.base/java.util=ALL-UNNAMED
```

## Common Paths (Update for Your Environment)

```bash
# Java Installations
JAVA8_HOME=/usr/lpp/java/J8.0_64
JAVA21_HOME=/usr/lpp/java/J21.0_64

# WebSphere
WAS_HOME=/usr/lpp/websphere/AppServer
PROFILE_ROOT=/usr/lpp/websphere/AppServer/profiles/default

# Logs
SYSTEMOUT_LOG=${PROFILE_ROOT}/logs/server1/SystemOut.log
GC_LOG=${PROFILE_ROOT}/logs/server1/gc.log

# Backup
BACKUP_DIR=/backup/websphere/java_upgrade_YYYYMMDD_HHMMSS
```

## Verification Commands

```bash
# Check Java version
${JAVA_HOME}/bin/java -version

# Check WebSphere version
${WAS_HOME}/bin/versionInfo.sh

# Check server status
${WAS_HOME}/bin/serverStatus.sh -all

# Check for errors
tail -100 ${SYSTEMOUT_LOG} | grep -i error

# Check memory usage
ps -ef | grep java | grep WebSphere
```

## Rollback Commands (Emergency)

```bash
# 1. Stop server
cd /usr/lpp/websphere/AppServer/bin
./stopServer.sh server1

# 2. Restore Java 8 configuration
BACKUP_DIR="/backup/websphere/java_upgrade_YYYYMMDD_HHMMSS"
PROFILE_ROOT="/usr/lpp/websphere/AppServer/profiles/default"

cd ${BACKUP_DIR}
tar -xzf was_bin.tar.gz -C /tmp
cp /tmp/bin/setupCmdLine.sh ${PROFILE_ROOT}/bin/

# 3. Restore full configuration
tar -xzf was_config.tar.gz -C ${PROFILE_ROOT}

# 4. Start server
cd /usr/lpp/websphere/AppServer/bin
./startServer.sh server1

# See ROLLBACK_PROCEDURE.md for complete steps
```

## Important URLs

```
Admin Console: https://hostname:9043/ibm/console
HTTP Port: http://hostname:9080
HTTPS Port: https://hostname:9443
```

## Troubleshooting Quick Fixes

### Server Won't Start
```bash
# Check Java path
ls -la ${JAVA_HOME}/bin/java

# Check permissions
chmod -R 755 ${PROFILE_ROOT}/bin

# Check ports
netstat -an | grep -E "9060|9080|9443"
```

### Application Errors
```bash
# Check recent logs
tail -200 ${SYSTEMOUT_LOG}

# Check for reflection warnings
grep "illegal reflective access" ${SYSTEMOUT_LOG}

# Add module opens if needed (in setupCmdLine.sh)
--add-opens java.base/java.lang=ALL-UNNAMED
```

### Performance Issues
```bash
# Check GC logs
tail -100 ${GC_LOG}

# Monitor memory
ps -p $(pgrep -f WebSphere) -o pid,vsz,rss,pmem

# Consider switching GC
-XX:+UseZGC  # or -XX:+UseShenandoahGC
```

## Support Contacts

| Team | Contact | Purpose |
|------|---------|---------|
| WebSphere Support | [Contact] | WebSphere issues |
| Java Support | [Contact] | Java/JVM issues |
| z/OS Systems | [Contact] | z/OS platform issues |
| Application Teams | [Contact] | Application compatibility |

## Timeline Estimates

| Phase | Duration | Notes |
|-------|----------|-------|
| Pre-upgrade checks | 30 min | Run scripts, review |
| Backup | 20 min | JCL execution |
| Java 21 install | 15 min | Download, extract |
| Config update | 30 min | Manual or wsadmin |
| Server restart | 15 min | Stop, start, verify |
| Validation | 45 min | Run tests, review |
| **Total** | **~3 hours** | Plus buffer time |

## Success Criteria

- ✓ Java version shows 21.x
- ✓ Server starts without errors
- ✓ All applications deploy successfully
- ✓ No critical errors in logs
- ✓ Admin console accessible
- ✓ Application functionality verified
- ✓ Performance acceptable

## Red Flags (Consider Rollback)

- ✗ Server fails to start after 3 attempts
- ✗ Multiple applications fail to deploy
- ✗ Critical functionality broken
- ✗ Severe performance degradation (>50%)
- ✗ Security vulnerabilities exposed
- ✗ Data corruption detected

## Post-Upgrade Monitoring (First 48 Hours)

```bash
# Monitor every 2 hours
watch -n 7200 '
  echo "=== Server Status ===";
  ${WAS_HOME}/bin/serverStatus.sh -all;
  echo "";
  echo "=== Recent Errors ===";
  tail -50 ${SYSTEMOUT_LOG} | grep -i error;
  echo "";
  echo "=== Memory Usage ===";
  ps -ef | grep java | grep WebSphere | head -1;
'
```

## Files Created by This Upgrade

1. **WEBSPHERE_JAVA21_UPGRADE_GUIDE.md** - Complete upgrade guide
2. **pre_upgrade_checklist.sh** - Pre-upgrade assessment script
3. **BACKUP_WAS_CONFIG.jcl** - Backup JCL job
4. **update_java_config.py** - wsadmin configuration script
5. **post_upgrade_validation.sh** - Post-upgrade validation script
6. **ROLLBACK_PROCEDURE.md** - Rollback instructions
7. **QUICK_REFERENCE.md** - This quick reference

## Next Steps After Successful Upgrade

1. Monitor for 48 hours
2. Document any issues and resolutions
3. Update runbooks with lessons learned
4. Schedule follow-up review meeting
5. Plan for other environments (if applicable)
6. Archive upgrade documentation
7. Update disaster recovery procedures

---

**For detailed instructions, always refer to the main guide: WEBSPHERE_JAVA21_UPGRADE_GUIDE.md**