#define _POSIX_C_SOURCE 200809L

#include <signal.h>
#include <stdio.h>
#include <unistd.h>

static volatile sig_atomic_t running = 1;

static void stop(int signal_number) {
  (void)signal_number;
  running = 0;
}

int main(void) {
  struct sigaction action = {0};
  action.sa_handler = stop;
  sigemptyset(&action.sa_mask);

  if (sigaction(SIGINT, &action, NULL) != 0 ||
      sigaction(SIGTERM, &action, NULL) != 0) {
    return 1;
  }

  puts("Hello from C");
  fflush(stdout);

  while (running) {
    pause();
  }

  return 0;
}
