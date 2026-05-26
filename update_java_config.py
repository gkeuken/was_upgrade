#!/usr/bin/env python
################################################################################
# wsadmin Script: update_java_config.py
# 
# Purpose: Update WebSphere Java configuration from Java 8 to Java 21
# Usage: wsadmin.sh -lang jython -f update_java_config.py
#
# Prerequisites:
# - WebSphere server must be running
# - User must have administrative privileges
# - Java 21 must be installed on the system
################################################################################

import sys
import os

# Configuration
JAVA21_HOME = "/usr/lpp/java/J21.0_64"
NODE_NAME = "your_node_name"  # Update with actual node name
SERVER_NAME = "server1"        # Update with actual server name

print "=========================================="
print "WebSphere Java 21 Configuration Update"
print "=========================================="
print ""

def validateJavaHome(javaHome):
    """Validate that Java home exists and contains java executable"""
    print "Validating Java home: " + javaHome
    
    # Note: In wsadmin, we can't directly check filesystem
    # This should be done before running the script
    print "WARNING: Ensure Java 21 is installed at: " + javaHome
    print "         Verify with: ls -la " + javaHome + "/bin/java"
    print ""
    
    response = raw_input("Is Java 21 installed at this location? (yes/no): ")
    if response.lower() != "yes":
        print "ERROR: Java 21 not confirmed. Exiting."
        sys.exit(1)

def backupCurrentConfig():
    """Backup current JVM configuration"""
    print "Backing up current JVM configuration..."
    
    try:
        # Get current JVM properties
        jvm = AdminConfig.list('JavaVirtualMachine', 
                               AdminConfig.getid('/Node:' + NODE_NAME + 
                                                '/Server:' + SERVER_NAME + '/'))
        
        if jvm:
            print "Current JVM Configuration:"
            print AdminConfig.show(jvm)
            print ""
        else:
            print "WARNING: Could not retrieve current JVM configuration"
    except:
        print "ERROR: Failed to backup configuration"
        print sys.exc_info()[0]

def getCurrentJavaHome():
    """Get current Java home setting"""
    print "Retrieving current Java home..."
    
    try:
        jvm = AdminConfig.list('JavaVirtualMachine',
                               AdminConfig.getid('/Node:' + NODE_NAME + 
                                                '/Server:' + SERVER_NAME + '/'))
        
        if jvm:
            javaHome = AdminConfig.showAttribute(jvm, 'javaHome')
            print "Current Java Home: " + str(javaHome)
            return javaHome
        else:
            print "ERROR: Could not retrieve JVM configuration"
            return None
    except:
        print "ERROR: Failed to get Java home"
        print sys.exc_info()[0]
        return None

def updateJavaHome(newJavaHome):
    """Update Java home to Java 21"""
    print "Updating Java home to: " + newJavaHome
    
    try:
        # Get JVM configuration
        jvm = AdminConfig.list('JavaVirtualMachine',
                               AdminConfig.getid('/Node:' + NODE_NAME + 
                                                '/Server:' + SERVER_NAME + '/'))
        
        if jvm:
            # Update Java home
            AdminConfig.modify(jvm, [['javaHome', newJavaHome]])
            print "✓ Java home updated successfully"
            return True
        else:
            print "ERROR: Could not find JVM configuration"
            return False
    except:
        print "ERROR: Failed to update Java home"
        print sys.exc_info()[0]
        return False

def updateJVMArguments():
    """Update JVM arguments for Java 21 compatibility"""
    print "Updating JVM arguments for Java 21..."
    
    try:
        jvm = AdminConfig.list('JavaVirtualMachine',
                               AdminConfig.getid('/Node:' + NODE_NAME + 
                                                '/Server:' + SERVER_NAME + '/'))
        
        if not jvm:
            print "ERROR: Could not find JVM configuration"
            return False
        
        # Get current generic JVM arguments
        currentArgs = AdminConfig.showAttribute(jvm, 'genericJvmArguments')
        print "Current JVM arguments: " + str(currentArgs)
        print ""
        
        # Arguments to remove (Java 8 specific)
        removeArgs = [
            '-XX:+UseConcMarkSweepGC',  # CMS removed in Java 14
            '-XX:MaxPermSize',           # PermGen removed in Java 8
            '-XX:PermSize'
        ]
        
        # Arguments to add for Java 21
        addArgs = [
            '-XX:+UseG1GC',                                    # Use G1 GC
            '-XX:MaxRAMPercentage=75.0',                       # Container-aware memory
            '-XX:InitialRAMPercentage=50.0',                   # Initial memory
            '--add-opens java.base/java.lang=ALL-UNNAMED',     # For reflection
            '--add-opens java.base/java.util=ALL-UNNAMED'      # For reflection
        ]
        
        # Build new arguments string
        if currentArgs:
            argsList = currentArgs.split()
            # Remove obsolete arguments
            argsList = [arg for arg in argsList if not any(rem in arg for rem in removeArgs)]
            # Add new arguments
            for arg in addArgs:
                if arg not in argsList:
                    argsList.append(arg)
            newArgs = ' '.join(argsList)
        else:
            newArgs = ' '.join(addArgs)
        
        print "New JVM arguments: " + newArgs
        print ""
        
        # Update JVM arguments
        AdminConfig.modify(jvm, [['genericJvmArguments', newArgs]])
        print "✓ JVM arguments updated successfully"
        return True
        
    except:
        print "ERROR: Failed to update JVM arguments"
        print sys.exc_info()[0]
        return False

def updateHeapSettings():
    """Update heap settings for Java 21"""
    print "Reviewing heap settings..."
    
    try:
        jvm = AdminConfig.list('JavaVirtualMachine',
                               AdminConfig.getid('/Node:' + NODE_NAME + 
                                                '/Server:' + SERVER_NAME + '/'))
        
        if not jvm:
            print "ERROR: Could not find JVM configuration"
            return False
        
        # Get current heap settings
        initialHeap = AdminConfig.showAttribute(jvm, 'initialHeapSize')
        maxHeap = AdminConfig.showAttribute(jvm, 'maximumHeapSize')
        
        print "Current Initial Heap: " + str(initialHeap) + " MB"
        print "Current Maximum Heap: " + str(maxHeap) + " MB"
        print ""
        print "NOTE: Java 21 may have different memory characteristics."
        print "      Monitor memory usage after upgrade and adjust if needed."
        print ""
        
        return True
        
    except:
        print "ERROR: Failed to review heap settings"
        print sys.exc_info()[0]
        return False

def saveConfiguration():
    """Save the configuration changes"""
    print "Saving configuration..."
    
    try:
        AdminConfig.save()
        print "✓ Configuration saved successfully"
        return True
    except:
        print "ERROR: Failed to save configuration"
        print sys.exc_info()[0]
        return False

def syncNodes():
    """Synchronize nodes with the configuration"""
    print "Synchronizing nodes..."
    
    try:
        # Get node sync object
        nodeSyncList = AdminControl.completeObjectName('type=NodeSync,node=' + NODE_NAME + ',*')
        
        if nodeSyncList:
            # Sync the node
            AdminControl.invoke(nodeSyncList, 'sync')
            print "✓ Node synchronized successfully"
            return True
        else:
            print "WARNING: Could not find NodeSync object"
            print "         Manual node synchronization may be required"
            return True
    except:
        print "WARNING: Node synchronization failed"
        print sys.exc_info()[0]
        print "         Manual node synchronization may be required"
        return True

def main():
    """Main execution function"""
    print "Starting WebSphere Java 21 configuration update..."
    print ""
    
    # Validate Java 21 installation
    validateJavaHome(JAVA21_HOME)
    
    # Backup current configuration
    backupCurrentConfig()
    
    # Get current Java home
    currentJavaHome = getCurrentJavaHome()
    if currentJavaHome:
        print "Backing up current Java home: " + currentJavaHome
        print ""
    
    # Confirm before proceeding
    print "=========================================="
    print "CONFIRMATION REQUIRED"
    print "=========================================="
    print "This script will:"
    print "1. Update Java home to: " + JAVA21_HOME
    print "2. Update JVM arguments for Java 21"
    print "3. Save configuration changes"
    print ""
    print "Node: " + NODE_NAME
    print "Server: " + SERVER_NAME
    print ""
    
    response = raw_input("Proceed with update? (yes/no): ")
    if response.lower() != "yes":
        print "Update cancelled by user"
        sys.exit(0)
    
    print ""
    print "Proceeding with update..."
    print ""
    
    # Update Java home
    if not updateJavaHome(JAVA21_HOME):
        print "ERROR: Failed to update Java home. Aborting."
        sys.exit(1)
    
    # Update JVM arguments
    if not updateJVMArguments():
        print "WARNING: Failed to update JVM arguments"
        print "         Manual review may be required"
    
    # Review heap settings
    updateHeapSettings()
    
    # Save configuration
    if not saveConfiguration():
        print "ERROR: Failed to save configuration. Changes not applied."
        sys.exit(1)
    
    # Sync nodes
    syncNodes()
    
    print ""
    print "=========================================="
    print "Configuration Update Complete"
    print "=========================================="
    print ""
    print "NEXT STEPS:"
    print "1. Review the configuration changes"
    print "2. Stop the WebSphere server"
    print "3. Start the WebSphere server"
    print "4. Monitor logs for any issues"
    print "5. Verify Java version: java -version"
    print ""
    print "Server restart command:"
    print "  stopServer.sh " + SERVER_NAME
    print "  startServer.sh " + SERVER_NAME
    print ""

# Execute main function
if __name__ == "__main__":
    main()

# Made with Bob
