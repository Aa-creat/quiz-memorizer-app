#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include "flutter_window.h"
#include "utils.h"

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  int x = 10;
  int y = 10;
  int width = 1280;
  int height = 720;

  HKEY hKey;
  if (::RegOpenKeyExW(HKEY_CURRENT_USER, L"Software\\LocalStudyCards", 0, KEY_READ, &hKey) == ERROR_SUCCESS) {
    DWORD dwType = REG_DWORD;
    DWORD dwSize = sizeof(DWORD);
    DWORD val;
    if (::RegQueryValueExW(hKey, L"WindowX", nullptr, &dwType, reinterpret_cast<BYTE*>(&val), &dwSize) == ERROR_SUCCESS) x = val;
    if (::RegQueryValueExW(hKey, L"WindowY", nullptr, &dwType, reinterpret_cast<BYTE*>(&val), &dwSize) == ERROR_SUCCESS) y = val;
    if (::RegQueryValueExW(hKey, L"WindowWidth", nullptr, &dwType, reinterpret_cast<BYTE*>(&val), &dwSize) == ERROR_SUCCESS) width = val;
    if (::RegQueryValueExW(hKey, L"WindowHeight", nullptr, &dwType, reinterpret_cast<BYTE*>(&val), &dwSize) == ERROR_SUCCESS) height = val;
    ::RegCloseKey(hKey);
  }

  int screenWidth = ::GetSystemMetrics(SM_CXSCREEN);
  int screenHeight = ::GetSystemMetrics(SM_CYSCREEN);
  if (x < -100 || x > screenWidth - 100) x = 10;
  if (y < -100 || y > screenHeight - 100) y = 10;
  if (width < 300 || width > screenWidth * 2) width = 1280;
  if (height < 200 || height > screenHeight * 2) height = 720;

  FlutterWindow window(project);
  Win32Window::Point origin(x, y);
  Win32Window::Size size(width, height);
  if (!window.Create(L"题库记忆", origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}
