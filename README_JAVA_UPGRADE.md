# WebSphere z/OS Java 8 to Java 21 Upgrade Project

## Overview

This repository contains comprehensive documentation and scripts for upgrading WebSphere Application Server 9.0.5.x on z/OS from Java 8 SR7 to Java 21 (LTS).

**Important Note**: The original request mentioned Java 25, but Java 25 is not yet released. This upgrade targets Java 21, which is the latest Long-Term Support (LTS) version available as of 2026.

## Project Status

✅ **Documentation Phase Complete**

The following items have been completed:
- ✅ Environment assessment procedures
- ✅ Compatibility review and requirements
- ✅ Upgrade strategy and procedures
- ✅ Rollback procedures
- ✅ Validation scripts
- ✅ Backup procedures

**Next Steps**: Testing in non-production environment

## Documentation Structure

### 📘 Main Documents

1. **[WEBSPHERE_JAVA21_UPGRADE_GUIDE.md](WEBSPHERE_JAVA21_UPGRADE_GUIDE.md)**
   - Complete step-by-step upgrade guide
   - Prerequisites and requirements
   - Detailed upgrade procedures
   - Common issues and solutions
   - Best practices

2. **[ROLLBACK_PROCEDURE.md](ROLLBACK_PROCEDURE.md)**
   - Emergency rollback procedures
   - Step-by-step rollback instructions
   - Troubleshooting rollback issues
   - Success criteria

3. **[QUICK_REFERENCE.md](QUICK_REFERENCE.md)**
   - Quick command reference
   - Common paths and URLs
   - Troubleshooting quick fixes
   - Timeline estimates

### 🔧 Scripts and Tools

4. **[pre_upgrade_checklist.sh](pre_upgrade_checklist.sh)**
   - Pre-upgrade environment assessment
   - System information gathering
   - Compatibility checks
   - Usage: `./pre_upgrade_checklist.sh > pre_upgrade_report.txt`

5. **[BACKUP_WAS_CONFIG.jcl](BACKUP_WAS_CONFIG.jcl)**
   - JCL job for backing up WebSphere configuration
   - Backs up profiles, configs, apps, and security
   - Creates timestamped backup directory
   - Usage: Submit via JES

6. **[update_java_config.py](update_java_config.py)**
   - wsadmin Jython script for updating Java configuration
   - Updates Java home path
   - Modifies JVM arguments for Java 21
   - Usage: `wsadmin.sh -lang jython -f update_java_config.py`

7. **[post_upgrade_validation.sh](post_upgrade_validation.sh)**
   - Post-upgrade validation script
   - 10 comprehensive validation tests
   - Generates detailed validation report
   - Usage: `./post_upgrade_validation.sh > validation_report.txt`

## Quick Start Guide

### Phase 1: Preparation (Before Upgrade)

```bash
# 1. Make scripts executable
chmod +x pre_upgrade_checklist.sh
chmod +x post_upgrade_validation.sh

# 2. Run pre-upgrade assessment
./pre_upgrade_checklist.sh > pre_upgrade_report.txt

# 3. Review the assessment report
cat pre_upgrade_report.txt

# 4. Submit backup JCL
# Edit BACKUP_WAS_CONFIG.jcl with your environment details
# Submit via JES and verify completion

# 5. Review main upgrade guide
cat WEBSPHERE_JAVA21_UPGRADE_GUIDE.md
```

### Phase 2: Upgrade Execution

Follow the detailed steps in [WEBSPHERE_JAVA21_UPGRADE_GUIDE.md](WEBSPHERE_JAVA21_UPGRADE_GUIDE.md):

1. Stop WebSphere server
2. Install Java 21 SDK
3. Update WebSphere configuration
4. Update JVM arguments
5. Start WebSphere server
6. Run validation

### Phase 3: Validation

```bash
# Run comprehensive validation
./post_upgrade_validation.sh > validation_report.txt

# Review results
cat validation_report.txt

# Monitor for 48 hours
tail -f /usr/lpp/websphere/AppServer/profiles/default/logs/server1/SystemOut.log
```

### Emergency Rollback

If issues occur, follow [ROLLBACK_PROCEDURE.md](ROLLBACK_PROCEDURE.md):

```bash
# Quick rollback commands
cd /usr/lpp/websphere/AppServer/bin
./stopServer.sh server1

# Restore configuration from backup
BACKUP_DIR="/backup/websphere/java_upgrade_YYYYMMDD_HHMMSS"
# ... (see ROLLBACK_PROCEDURE.md for complete steps)
```

## Key Upgrade Considerations

### Java 21 Changes from Java 8

1. **Removed Features**
   - CMS Garbage Collector (use G1GC or ZGC)
   - PermGen space (replaced by Metaspace in Java 8)
   - Java EE modules (use Jakarta EE)

2. **New Features**
   - Enhanced G1GC as default
   - Virtual Threads (Project Loom)
   - Pattern Matching
   - Records
   - Sealed Classes
   - Text Blocks

3. **Security Changes**
   - TLS 1.0/1.1 disabled by default
   - Updated cipher suites
   - Enhanced security algorithms

### WebSphere Compatibility

- **Minimum Version**: WebSphere 9.0.5.0
- **Recommended**: WebSphere 9.0.5.17 or later
- **z/OS Version**: z/OS 2.4 or later (recommended: 2.5+)

### Critical JVM Arguments

**Remove (Java 8 specific)**:
```
-XX:+UseConcMarkSweepGC
-XX:MaxPermSize=256m
```

**Add (Java 21 recommended)**:
```
-XX:+UseG1GC
-XX:MaxRAMPercentage=75.0
--add-opens java.base/java.lang=ALL-UNNAMED
```

## File Inventory

| File | Type | Purpose | Size |
|------|------|---------|------|
| WEBSPHERE_JAVA21_UPGRADE_GUIDE.md | Documentation | Main upgrade guide | ~15KB |
| ROLLBACK_PROCEDURE.md | Documentation | Rollback procedures | ~20KB |
| QUICK_REFERENCE.md | Documentation | Quick reference | ~12KB |
| pre_upgrade_checklist.sh | Shell Script | Pre-upgrade assessment | ~8KB |
| BACKUP_WAS_CONFIG.jcl | JCL | Backup configuration | ~9KB |
| update_java_config.py | Jython Script | Update configuration | ~13KB |
| post_upgrade_validation.sh | Shell Script | Post-upgrade validation | ~14KB |
| README_JAVA_UPGRADE.md | Documentation | This file | ~8KB |

## Environment Variables

Ensure these are set correctly:

```bash
export JAVA_HOME=/usr/lpp/java/J21.0_64
export WAS_HOME=/usr/lpp/websphere/AppServer
export PATH=${JAVA_HOME}/bin:${WAS_HOME}/bin:${PATH}
```

## Common Paths (Update for Your Environment)

```bash
# Java Installations
JAVA8_HOME=/usr/lpp/java/J8.0_64
JAVA21_HOME=/usr/lpp/java/J21.0_64

# WebSphere
WAS_HOME=/usr/lpp/websphere/AppServer
PROFILE_ROOT=${WAS_HOME}/profiles/default

# Logs
SYSTEMOUT_LOG=${PROFILE_ROOT}/logs/server1/SystemOut.log
SYSTEMERR_LOG=${PROFILE_ROOT}/logs/server1/SystemErr.log
GC_LOG=${PROFILE_ROOT}/logs/server1/gc.log

# Backup
BACKUP_BASE=/backup/websphere
```

## Testing Strategy

### Non-Production Testing

Before production upgrade:

1. **Development Environment**
   - Test basic upgrade procedure
   - Validate scripts
   - Document any issues

2. **Test Environment**
   - Full upgrade with all applications
   - Performance testing
   - Integration testing
   - Security testing

3. **Pre-Production/UAT**
   - Final validation
   - User acceptance testing
   - Performance benchmarking
   - Rollback testing

### Production Upgrade

- Schedule during maintenance window
- Have rollback plan ready
- Monitor closely for 48 hours
- Keep support teams on standby

## Success Criteria

The upgrade is successful when:

- ✅ Java version shows 21.x
- ✅ WebSphere server starts without errors
- ✅ All applications deploy successfully
- ✅ No critical errors in logs
- ✅ Admin console accessible
- ✅ Application functionality verified
- ✅ Performance meets or exceeds baseline
- ✅ Security configurations intact
- ✅ Database connections working
- ✅ Web services responding

## Rollback Criteria

Consider rollback if:

- ❌ Server fails to start after 3 attempts
- ❌ Multiple critical applications fail
- ❌ Severe performance degradation (>50%)
- ❌ Security vulnerabilities exposed
- ❌ Data corruption detected
- ❌ Unresolvable compatibility issues

## Support and Resources

### IBM Resources

- [IBM WebSphere for z/OS Documentation](https://www.ibm.com/docs/en/was-zos)
- [IBM Java SDK for z/OS](https://www.ibm.com/docs/en/sdk-java-technology)
- [IBM Support Portal](https://www.ibm.com/support)

### Internal Resources

- WebSphere Support Team: [Contact Info]
- Java Support Team: [Contact Info]
- z/OS Systems Programming: [Contact Info]
- Application Development Teams: [Contact Info]

## Timeline and Effort

### Estimated Timeline

| Phase | Duration | Notes |
|-------|----------|-------|
| Preparation | 1-2 days | Assessment, planning, backup |
| Non-Prod Testing | 1-2 weeks | Dev, Test, UAT environments |
| Production Upgrade | 3-4 hours | During maintenance window |
| Validation | 2-3 days | Monitoring and testing |
| **Total** | **2-3 weeks** | End-to-end |

### Resource Requirements

- z/OS Systems Programmer (lead)
- WebSphere Administrator
- Application Support Team
- Database Administrator (standby)
- Network Team (standby)

## Risk Assessment

| Risk | Probability | Impact | Mitigation |
|------|-------------|--------|------------|
| Application incompatibility | Medium | High | Thorough testing in non-prod |
| Performance degradation | Low | High | Performance testing, tuning |
| Rollback required | Low | Medium | Tested rollback procedure |
| Extended downtime | Low | High | Practice in non-prod |
| Security issues | Low | High | Security review, testing |

## Change Management

- **Change Request**: [CR Number]
- **Approval Required**: Yes
- **Maintenance Window**: [Date/Time]
- **Rollback Window**: 2 hours
- **Communication Plan**: [Details]

## Post-Upgrade Activities

1. **Immediate (0-48 hours)**
   - Monitor logs continuously
   - Validate all critical functions
   - Address any issues immediately
   - Keep rollback option available

2. **Short-term (1-2 weeks)**
   - Performance monitoring
   - User feedback collection
   - Issue resolution
   - Documentation updates

3. **Long-term (1 month+)**
   - Performance optimization
   - Lessons learned documentation
   - Update disaster recovery procedures
   - Plan for other environments

## Version History

| Version | Date | Author | Changes |
|---------|------|--------|---------|
| 1.0 | 2026-05-26 | Bob (AI Assistant) | Initial documentation |

## License and Disclaimer

This documentation is provided as-is for upgrading WebSphere on z/OS from Java 8 to Java 21. Always test thoroughly in non-production environments before applying to production. Consult with IBM support for environment-specific guidance.

---

**For questions or issues, contact your WebSphere support team or z/OS systems programming team.**

**Last Updated**: 2026-05-26