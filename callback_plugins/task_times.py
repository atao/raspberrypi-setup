"""Print the time spent by each task, only at the end of the run.

ansible.posix.profile_tasks also prints a timing line under every task, and
older versions of the collection cannot turn it off.
"""

import time

from ansible.plugins.callback import CallbackBase

DOCUMENTATION = """
name: task_times
type: aggregate
short_description: time spent per task, shown at the end of the run
description:
  - Lists every task by decreasing duration, then the total time.
"""

WIDTH = 100


class CallbackModule(CallbackBase):
    CALLBACK_VERSION = 2.0
    CALLBACK_TYPE = "aggregate"
    CALLBACK_NAME = "task_times"
    CALLBACK_NEEDS_ENABLED = True

    def __init__(self):
        super().__init__()
        self.start = time.monotonic()
        self.current = None
        self.tasks = []  # [name, seconds]

    def _stop_current(self):
        if self.current:
            name, started = self.current
            self.tasks.append([name, time.monotonic() - started])
            self.current = None

    def _start_task(self, task):
        self._stop_current()
        self.current = (task.get_name(), time.monotonic())

    def v2_playbook_on_play_start(self, play):
        self._stop_current()

    def v2_playbook_on_task_start(self, task, is_conditional):
        self._start_task(task)

    def v2_playbook_on_handler_task_start(self, task):
        self._start_task(task)

    def v2_playbook_on_stats(self, stats):
        self._stop_current()
        self._display.banner("TASK TIMES")
        for name, seconds in sorted(self.tasks, key=lambda t: t[1], reverse=True):
            self._display.display(f"{name + ' ':-<{WIDTH}} {seconds:7.2f}s")
        total = time.monotonic() - self.start
        self._display.display(f"{'Total ':-<{WIDTH}} {total:7.2f}s")
