#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>
#include <combaseapi.h>

#include "flutter_window.h"
#include "utils.h"

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // Книгу открывают из любой папки. Программы и библиотеки оттуда запускаться не должны.
  ::SetEnvironmentVariableW(L"NoDefaultCurrentDirectoryInExePath", L"1");
  ::SetDllDirectoryW(L"");

  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Flutter's timer thread posts a wake-up message to this thread and then parks
  // itself. With a single logical CPU the priority boost given to a woken thread
  // lets this thread run first, the timer never parks and both threads spin
  // forever (TimerThread::TimerThreadMain in the engine). Without the boost the
  // timer thread finishes its step first.
  ::SetThreadPriorityBoost(::GetCurrentThread(), TRUE);

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  // mpv talks to the Windows audio library. Without a sound device the system may
  // unload that library before mpv lets go of it, and closing a player crashes.
  // Keeping the multithreaded apartment alive keeps the library loaded (QA-224).
  CO_MTA_USAGE_COOKIE mta = nullptr;
  ::CoIncrementMTAUsage(&mta);

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(1280, 720);
  if (!window.Create(L"KoeShelf", origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  // Dart has already saved its state and released players and web pages before
  // it asked to quit. Tearing the engine down while video textures are still
  // registered crashes inside flutter_windows.dll, so the process ends here.
  ::TerminateProcess(::GetCurrentProcess(), EXIT_SUCCESS);
  return EXIT_SUCCESS;
}
