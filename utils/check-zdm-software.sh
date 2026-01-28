#!/bin/bash
# ==============================================================================
# ZDM Installation Validation - Simple Manual Commands
# ==============================================================================
# Execute these commands one by one to validate ZDM installation
# ==============================================================================

# 1. Check ZDM service status
#    Expected: Running: true, with RMI port 8897, HTTP port 8898, MySQL on 8899
sudo -u zdmuser /u01/app/zdmhome/bin/zdmservice status

#If service is topped, you can start it with:
sudo -u zdmuser /u01/app/zdmhome/bin/zdmservice start

# 2. Test ZDM CLI
#    Expected: "No image has been configured" (before any migration setup)
sudo -u zdmuser /u01/app/zdmhome/bin/zdmcli query image

# 3. Verify MySQL port 8899 (service must be running)
#    Expected: LISTEN on port 8899 by java process
sudo netstat -tlnp | grep 8899
# OR use: sudo ss -tlnp | grep 8899

# 4. Check ZDM user
#    Expected: uid=54321(zdmuser) gid=54322(zdm) groups=54322(zdm)
id zdmuser

# 5. Verify ZDM directories
#    Expected: Directories exist with zdmuser:zdm ownership
ls -la /u01/app/zdmhome/
ls -la /u01/app/zdmbase/

# 6. Check swap space
#    Expected: At least 500 MB (2.0 GB configured)
free -h

# 7. Check ZDM processes (service must be running)
#    Expected: java processes owned by zdmuser on ports 8897, 8898, 8899
ps aux | grep -i zdm


