# WebSphere z/OS Java 8 to Java 21 Upgrade Guide

## Overview
This guide provides step-by-step instructions for upgrading WebSphere Application Server 9.0.5.x on z/OS from Java 8 SR7 to Java 21.

## Environment Details
- **Current WebSphere Version**: 9.0.5.x
- **Current Java Version**: Java 8 SR7
- **Target Java Version**: Java 21 (LTS)
- **Platform**: z/OS

## Prerequisites

### 1. WebSphere Version Requirements
- WebSphere 9.0.5.0 or later is required for Java 21 support
- Minimum fix pack: 9.0.5.17 or later (verify with IBM support)
- Check current version: `versionInfo.sh` or review server logs

### 2. System Requirements
- z/OS 2.4 or later (recommended: z/OS 2.5 or 3.1)
- Sufficient DASD space for Java 21 installation (~500MB)
- Memory: Review and adjust JVM heap settings (Java 21 may have different memory characteristics)

### 3. Compatibility Verification
- Review all applications for Java 21 compatibility
- Check third-party libraries and frameworks
- Verify JDBC drivers support Java 21
- Review custom JNI code if applicable

## Pre-Upgrade Tasks

### 1. Backup Current Environment
```
// Backup current Java installation
// Backup WebSphere configuration
// Backup application deployments
// Document current JVM settings
```

### 2. Document Current Configuration
Capture the following:
- JVM arguments in server.xml or JVM properties
- Classpath settings
- System properties
- Security settings (SSL/TLS configurations)
- RACF/SAF security settings

### 3. Review Breaking Changes
Java 21 includes changes from Java 9-21. Key areas to review:
- **Removed APIs**: Java EE modules (use Jakarta EE)
- **Security**: TLS 1.0/1.1 disabled by default
- **Garbage Collection**: G1GC is default (was Parallel GC in Java 8)
- **Module System**: Introduced in Java 9
- **Deprecated APIs**: Review deprecation warnings

## Upgrade Steps

### Step 1: Install Java 21 SDK for z/OS

1. **Download Java 21 SDK**
   - Obtain IBM Semeru Runtime (OpenJ9) for z/OS
   - Or IBM Java 21 SDK for z/OS
   - Download from IBM Fix Central or Passport Advantage

2. **Upload to z/OS**
   ```
   // Transfer PAX file to z/OS
   // Example USS path: /usr/lpp/java/J21.0_64
   ```

3. **Extract Java 21**
   ```bash
   cd /usr/lpp/java
   pax -rvf java21-sdk.pax
   chmod -R 755 J21.0_64
   ```

4. **Verify Installation**
   ```bash
   /usr/lpp/java/J21.0_64/bin/java -version
   ```

### Step 2: Update WebSphere Configuration

1. **Stop WebSphere Server**
   ```bash
   cd /usr/lpp/websphere/AppServer/bin
   ./stopServer.sh server1
   ```

2. **Update Java Home in WebSphere Profile**
   
   Edit `<profile_root>/bin/setupCmdLine.sh`:
   ```bash
   # Change JAVA_HOME
   export JAVA_HOME=/usr/lpp/java/J21.0_64
   ```

3. **Update server.xml or JVM Properties**
   
   For traditional WebSphere, update via Admin Console or wsadmin:
   ```python
   # wsadmin script example
   AdminTask.setJVMProperties('[-nodeName <node> -serverName server1 
     -jvmType SERVER -javaHome /usr/lpp/java/J21.0_64]')
   AdminConfig.save()
   ```

4. **Update JVM Arguments for Java 21**
   
   Remove obsolete Java 8 options:
   - Remove: `-XX:+UseConcMarkSweepGC` (CMS removed in Java 14)
   - Remove: `-XX:MaxPermSize` (PermGen removed in Java 8)
   
   Add/Update for Java 21:
   ```
   -XX:+UseG1GC (default, but explicit is good)
   -XX:MaxRAMPercentage=75.0
   -XX:InitialRAMPercentage=50.0
   --add-opens java.base/java.lang=ALL-UNNAMED (if needed for reflection)
   ```

### Step 3: Update Application Dependencies

1. **Review and Update Libraries**
   - Update JDBC drivers to Java 21 compatible versions
   - Update third-party frameworks (Spring, Hibernate, etc.)
   - Check for deprecated API usage

2. **Handle Module System Issues**
   
   If applications use internal APIs, add JVM arguments:
   ```
   --add-exports java.base/sun.security.x509=ALL-UNNAMED
   --add-opens java.base/java.lang=ALL-UNNAMED
   ```

3. **Update Security Configurations**
   - Review SSL/TLS settings (TLS 1.2+ required)
   - Update cipher suites if needed
   - Verify certificate compatibility

### Step 4: Testing

1. **Start WebSphere in Test Mode**
   ```bash
   ./startServer.sh server1
   ```

2. **Monitor Startup Logs**
   ```bash
   tail -f <profile_root>/logs/server1/SystemOut.log
   ```

3. **Check for Warnings/Errors**
   - Illegal reflective access warnings
   - ClassNotFoundException
   - NoClassDefFoundError
   - Deprecated API warnings

4. **Application Testing**
   - Functional testing of all applications
   - Performance testing (Java 21 may have different characteristics)
   - Load testing
   - Security testing

### Step 5: Performance Tuning

1. **Review Garbage Collection**
   ```bash
   # Enable GC logging
   -Xlog:gc*:file=<profile_root>/logs/server1/gc.log:time,level,tags
   ```

2. **Adjust Heap Settings**
   - Java 21 may have different memory requirements
   - Monitor with `-XX:+PrintFlagsFinal`
   - Use container-aware settings if in containers

3. **Review JIT Compilation**
   - OpenJ9 specific: `-Xjit` options
   - Monitor JIT compilation logs

## Rollback Procedure

If issues occur:

1. **Stop WebSphere**
   ```bash
   ./stopServer.sh server1
   ```

2. **Revert Java Home**
   - Update setupCmdLine.sh back to Java 8 path
   - Update server.xml/JVM properties

3. **Restore JVM Arguments**
   - Remove Java 21 specific arguments
   - Restore Java 8 arguments

4. **Restart WebSphere**
   ```bash
   ./startServer.sh server1
   ```

## Post-Upgrade Validation

### 1. Verify Java Version
```bash
cd <profile_root>/bin
./versionInfo.sh
# Should show Java 21
```

### 2. Application Health Checks
- Test all critical application functions
- Verify database connections
- Check web service endpoints
- Validate batch jobs

### 3. Performance Monitoring
- Monitor CPU usage
- Monitor memory usage
- Check response times
- Review garbage collection metrics

### 4. Log Review
- Check for any warnings or errors
- Review application logs
- Monitor system logs

## Common Issues and Solutions

### Issue 1: Illegal Reflective Access Warnings
**Solution**: Add `--add-opens` or `--add-exports` JVM arguments

### Issue 2: ClassNotFoundException for Java EE Classes
**Solution**: Add Jakarta EE dependencies or use WebSphere provided libraries

### Issue 3: TLS/SSL Connection Failures
**Solution**: Update security.properties or add `-Djdk.tls.client.protocols=TLSv1.2,TLSv1.3`

### Issue 4: Performance Degradation
**Solution**: 
- Review GC settings (switch to ZGC or Shenandoah if needed)
- Adjust heap sizes
- Review JIT compilation settings

### Issue 5: OutOfMemoryError
**Solution**: 
- Increase heap size
- Review for memory leaks
- Check for retained objects in new GC

## Best Practices

1. **Always test in non-production first**
2. **Perform upgrade during maintenance window**
3. **Have rollback plan ready**
4. **Monitor closely for 24-48 hours post-upgrade**
5. **Document all changes and customizations**
6. **Keep IBM support informed for enterprise environments**

## Additional Resources

- IBM WebSphere for z/OS Documentation
- Java 21 Release Notes
- IBM Semeru Runtime Documentation
- z/OS Java SDK Documentation

## Support Contacts

- IBM WebSphere Support
- IBM Java Support for z/OS
- Internal z/OS Systems Programming team

---

**Document Version**: 1.0  
**Last Updated**: 2026-05-26  
**Author**: Bob (AI Assistant)