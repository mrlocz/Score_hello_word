#include <csignal>
#include <iostream>
#include <unistd.h>

namespace {
volatile std::sig_atomic_t running = 1;

void stop(int signal_number) {
  (void)signal_number;
  running = 0;
}
}  // namespace

int main() {
  if (std::signal(SIGINT, stop) == SIG_ERR ||
      std::signal(SIGTERM, stop) == SIG_ERR) {
    return 1;
  }

  std::cout << "Hello from C++" << std::endl;

  while (running) {
    pause();
  }

  return 0;
}
