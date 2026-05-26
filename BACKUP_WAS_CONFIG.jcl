//WASBACKP JOB (ACCT),'BACKUP WAS CONFIG',
//         CLASS=A,MSGCLASS=H,NOTIFY=&SYSUID,
//         MSGLEVEL=(1,1),REGION=0M
//*
//*********************************************************************
//* JOB: BACKUP_WAS_CONFIG.jcl
//* PURPOSE: Backup WebSphere configuration before Java upgrade
//* DESCRIPTION: Creates backup of WebSphere profiles, configs, and
//*              current Java installation information
//*********************************************************************
//*
//*-------------------------------------------------------------------
//* STEP 1: Create backup directory with timestamp
//*-------------------------------------------------------------------
//MKDIR    EXEC PGM=BPXBATCH
//STDOUT   DD SYSOUT=*
//STDERR   DD SYSOUT=*
//STDPARM  DD *
SH set -x;
   BACKUP_DATE=$(date +%Y%m%d_%H%M%S);
   BACKUP_DIR="/backup/websphere/java_upgrade_${BACKUP_DATE}";
   mkdir -p ${BACKUP_DIR};
   echo "Backup directory created: ${BACKUP_DIR}";
   echo ${BACKUP_DIR} > /tmp/was_backup_dir.txt;
/*
//*
//*-------------------------------------------------------------------
//* STEP 2: Backup WebSphere Profile Configuration
//*-------------------------------------------------------------------
//BKUPPROF EXEC PGM=BPXBATCH
//STDOUT   DD SYSOUT=*
//STDERR   DD SYSOUT=*
//STDPARM  DD *
SH set -x;
   BACKUP_DIR=$(cat /tmp/was_backup_dir.txt);
   WAS_PROFILE="/usr/lpp/websphere/AppServer/profiles/default";
   
   echo "Backing up WebSphere profile configuration...";
   
   # Backup server.xml and related configs
   if [ -d "${WAS_PROFILE}/config" ]; then
     tar -czf ${BACKUP_DIR}/was_config.tar.gz \
       -C ${WAS_PROFILE} config;
     echo "✓ Configuration backed up";
   fi;
   
   # Backup bin directory (includes setupCmdLine.sh)
   if [ -d "${WAS_PROFILE}/bin" ]; then
     tar -czf ${BACKUP_DIR}/was_bin.tar.gz \
       -C ${WAS_PROFILE} bin;
     echo "✓ Bin directory backed up";
   fi;
   
   # Backup properties files
   if [ -d "${WAS_PROFILE}/properties" ]; then
     tar -czf ${BACKUP_DIR}/was_properties.tar.gz \
       -C ${WAS_PROFILE} properties;
     echo "✓ Properties backed up";
   fi;
/*
//*
//*-------------------------------------------------------------------
//* STEP 3: Document Current Java Configuration
//*-------------------------------------------------------------------
//JAVADOC  EXEC PGM=BPXBATCH
//STDOUT   DD SYSOUT=*
//STDERR   DD SYSOUT=*
//STDPARM  DD *
SH set -x;
   BACKUP_DIR=$(cat /tmp/was_backup_dir.txt);
   DOC_FILE="${BACKUP_DIR}/java8_config.txt";
   
   echo "Documenting current Java configuration...";
   echo "========================================" > ${DOC_FILE};
   echo "Java 8 Configuration Documentation" >> ${DOC_FILE};
   echo "Date: $(date)" >> ${DOC_FILE};
   echo "========================================" >> ${DOC_FILE};
   echo "" >> ${DOC_FILE};
   
   # Java version
   echo "Current Java Version:" >> ${DOC_FILE};
   if [ -n "$JAVA_HOME" ]; then
     ${JAVA_HOME}/bin/java -version 2>> ${DOC_FILE};
   fi;
   echo "" >> ${DOC_FILE};
   
   # Java Home
   echo "JAVA_HOME: ${JAVA_HOME}" >> ${DOC_FILE};
   echo "" >> ${DOC_FILE};
   
   # JVM Properties
   echo "JVM Properties from setupCmdLine.sh:" >> ${DOC_FILE};
   WAS_PROFILE="/usr/lpp/websphere/AppServer/profiles/default";
   if [ -f "${WAS_PROFILE}/bin/setupCmdLine.sh" ]; then
     cat ${WAS_PROFILE}/bin/setupCmdLine.sh >> ${DOC_FILE};
   fi;
   echo "" >> ${DOC_FILE};
   
   echo "✓ Java configuration documented";
/*
//*
//*-------------------------------------------------------------------
//* STEP 4: Backup Installed Applications
//*-------------------------------------------------------------------
//BKUPAPPS EXEC PGM=BPXBATCH
//STDOUT   DD SYSOUT=*
//STDERR   DD SYSOUT=*
//STDPARM  DD *
SH set -x;
   BACKUP_DIR=$(cat /tmp/was_backup_dir.txt);
   WAS_PROFILE="/usr/lpp/websphere/AppServer/profiles/default";
   
   echo "Backing up installed applications...";
   
   if [ -d "${WAS_PROFILE}/installedApps" ]; then
     tar -czf ${BACKUP_DIR}/was_apps.tar.gz \
       -C ${WAS_PROFILE} installedApps;
     echo "✓ Applications backed up";
   fi;
   
   # List applications
   echo "Installed Applications:" > ${BACKUP_DIR}/app_list.txt;
   ls -la ${WAS_PROFILE}/installedApps >> ${BACKUP_DIR}/app_list.txt;
/*
//*
//*-------------------------------------------------------------------
//* STEP 5: Backup Security Configuration
//*-------------------------------------------------------------------
//BKUPSEC  EXEC PGM=BPXBATCH
//STDOUT   DD SYSOUT=*
//STDERR   DD SYSOUT=*
//STDPARM  DD *
SH set -x;
   BACKUP_DIR=$(cat /tmp/was_backup_dir.txt);
   
   echo "Backing up security configuration...";
   
   # Backup Java security files
   if [ -n "$JAVA_HOME" ]; then
     if [ -f "${JAVA_HOME}/jre/lib/security/java.security" ]; then
       cp ${JAVA_HOME}/jre/lib/security/java.security \
          ${BACKUP_DIR}/java.security.bak;
       echo "✓ java.security backed up";
     fi;
     
     if [ -f "${JAVA_HOME}/jre/lib/security/cacerts" ]; then
       cp ${JAVA_HOME}/jre/lib/security/cacerts \
          ${BACKUP_DIR}/cacerts.bak;
       echo "✓ cacerts backed up";
     fi;
   fi;
   
   # Backup WebSphere security
   WAS_PROFILE="/usr/lpp/websphere/AppServer/profiles/default";
   if [ -d "${WAS_PROFILE}/config/cells" ]; then
     find ${WAS_PROFILE}/config/cells -name "security.xml" \
       -exec cp {} ${BACKUP_DIR}/ \;;
     echo "✓ WebSphere security.xml backed up";
   fi;
/*
//*
//*-------------------------------------------------------------------
//* STEP 6: Create Backup Summary Report
//*-------------------------------------------------------------------
//SUMMARY  EXEC PGM=BPXBATCH
//STDOUT   DD SYSOUT=*
//STDERR   DD SYSOUT=*
//STDPARM  DD *
SH set -x;
   BACKUP_DIR=$(cat /tmp/was_backup_dir.txt);
   SUMMARY="${BACKUP_DIR}/BACKUP_SUMMARY.txt";
   
   echo "========================================" > ${SUMMARY};
   echo "WebSphere Backup Summary" >> ${SUMMARY};
   echo "Date: $(date)" >> ${SUMMARY};
   echo "========================================" >> ${SUMMARY};
   echo "" >> ${SUMMARY};
   
   echo "Backup Location: ${BACKUP_DIR}" >> ${SUMMARY};
   echo "" >> ${SUMMARY};
   
   echo "Backed up files:" >> ${SUMMARY};
   ls -lh ${BACKUP_DIR} >> ${SUMMARY};
   echo "" >> ${SUMMARY};
   
   echo "Total backup size:" >> ${SUMMARY};
   du -sh ${BACKUP_DIR} >> ${SUMMARY};
   echo "" >> ${SUMMARY};
   
   echo "========================================" >> ${SUMMARY};
   echo "Backup completed successfully" >> ${SUMMARY};
   echo "========================================" >> ${SUMMARY};
   
   cat ${SUMMARY};
   
   echo "";
   echo "IMPORTANT: Verify backup before proceeding with upgrade!";
   echo "Backup location: ${BACKUP_DIR}";
/*
//*
//*-------------------------------------------------------------------
//* STEP 7: Set Backup Permissions
//*-------------------------------------------------------------------
//SETPERM  EXEC PGM=BPXBATCH
//STDOUT   DD SYSOUT=*
//STDERR   DD SYSOUT=*
//STDPARM  DD *
SH set -x;
   BACKUP_DIR=$(cat /tmp/was_backup_dir.txt);
   
   # Set appropriate permissions
   chmod -R 750 ${BACKUP_DIR};
   
   echo "Backup permissions set";
   echo "Backup complete: ${BACKUP_DIR}";
/*
//

//* Made with Bob
