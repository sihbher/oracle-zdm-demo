"""
Custom Ansible callback plugin for ZDM deployment
Shows task execution times with status icons in the recap
"""
from ansible.plugins.callback import CallbackBase
from ansible import constants as C
from collections import OrderedDict
from datetime import datetime
import time

DOCUMENTATION = '''
callback: zdm_recap
type: aggregate
short_description: Display task timing with status icons
description:
  - This callback plugin shows task execution times with visual status indicators
  - Icons: ✅ (ok), ⚠️ (changed), ❌ (failed), ⏭️ (skipped)
  - Compatible with profile_tasks timing data
requirements:
  - Enable in ansible.cfg with "callbacks_enabled = zdm_recap, profile_tasks"
'''

class CallbackModule(CallbackBase):
    """
    Custom callback for displaying task results with icons and timing
    """
    CALLBACK_VERSION = 2.0
    CALLBACK_TYPE = 'aggregate'
    CALLBACK_NAME = 'zdm_recap'
    CALLBACK_NEEDS_WHITELIST = True

    def __init__(self):
        super(CallbackModule, self).__init__()
        self.task_stats = OrderedDict()
        self.task_start_times = {}
        self.play_start_time = None

    def v2_playbook_on_task_start(self, task, is_conditional):
        """Record task start time"""
        self.task_start_times[task._uuid] = time.time()

    def v2_runner_on_ok(self, result):
        """Track successful tasks"""
        self._record_task_result(result, 'ok')

    def v2_runner_on_failed(self, result, ignore_errors=False):
        """Track failed tasks"""
        self._record_task_result(result, 'failed')

    def v2_runner_on_skipped(self, result):
        """Track skipped tasks"""
        self._record_task_result(result, 'skipped')

    def v2_runner_on_unreachable(self, result):
        """Track unreachable hosts"""
        self._record_task_result(result, 'unreachable')

    def _record_task_result(self, result, status):
        """Record task execution result with timing"""
        task_uuid = result._task._uuid
        task_name = result._task.get_name()
        
        # Calculate duration
        duration = 0
        if task_uuid in self.task_start_times:
            duration = time.time() - self.task_start_times[task_uuid]
        
        # Store task info
        if task_uuid not in self.task_stats:
            self.task_stats[task_uuid] = {
                'name': task_name,
                'duration': duration,
                'status': status,
                'changed': result._result.get('changed', False)
            }

    def v2_playbook_on_stats(self, stats):
        """Display custom recap with icons and timing"""
        self._display.banner("DEPLOYMENT RECAP")
        
        # Summary stats
        hosts = sorted(stats.processed.keys())
        for host in hosts:
            summary = stats.summarize(host)
            
            total_tasks = sum([
                summary['ok'],
                summary['failures'],
                summary['skipped'],
                summary['unreachable']
            ])
            
            self._display.display("")
            self._display.display(f"Host: {host}")
            self._display.display(f"  ✅ OK: {summary['ok']}  |  ⚠️  Changed: {summary['changed']}  |  ❌ Failed: {summary['failures']}  |  ⏭️  Skipped: {summary['skipped']}")
            
            if summary['failures'] > 0 or summary['unreachable'] > 0:
                self._display.display(f"  🔴 Status: FAILED", color=C.COLOR_ERROR)
            elif summary['changed'] > 0:
                self._display.display(f"  🟡 Status: CHANGED", color=C.COLOR_CHANGED)
            else:
                self._display.display(f"  🟢 Status: SUCCESS", color=C.COLOR_OK)
        
        # Task timing details (from profile_tasks if available)
        self._display.display("")
        self._display.display("=" * 120)
        self._display.display("TOP 15 LONGEST TASKS")
        self._display.display("=" * 120)
        
        # Sort tasks by duration
        sorted_tasks = sorted(
            self.task_stats.items(),
            key=lambda x: x[1]['duration'],
            reverse=True
        )
        
        for idx, (uuid, task_info) in enumerate(sorted_tasks[:15], 1):
            duration = task_info['duration']
            status = task_info['status']
            changed = task_info['changed']
            name = task_info['name']
            
            # Choose icon based on status
            if status == 'failed' or status == 'unreachable':
                icon = "❌"
                color = C.COLOR_ERROR
            elif status == 'skipped':
                icon = "⏭️"
                color = C.COLOR_SKIP
            elif changed:
                icon = "⚠️"
                color = C.COLOR_CHANGED
            else:
                icon = "✅"
                color = C.COLOR_OK
            
            # Format duration
            duration_str = f"{duration:0.2f}s"
            
            # Display task line
            self._display.display(
                f"{icon} {duration_str:>8} - {name}",
                color=color
            )
        
        self._display.display("=" * 120)
