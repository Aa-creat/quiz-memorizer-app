#include "flutter_window.h"

#include <optional>

#include "flutter/generated_plugin_registrant.h"

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    this->Show();
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OnDestroy() {
  HWND hwnd = GetHandle();
  if (hwnd) {
    RECT rect;
    if (::GetWindowRect(hwnd, &rect)) {
      double scale_factor = 1.0;
      HMODULE user32 = ::GetModuleHandleA("User32.dll");
      if (user32) {
        typedef UINT(WINAPI* GetDpiForWindowProto)(HWND);
        auto get_dpi_for_window = reinterpret_cast<GetDpiForWindowProto>(::GetProcAddress(user32, "GetDpiForWindow"));
        if (get_dpi_for_window) {
          scale_factor = get_dpi_for_window(hwnd) / 96.0;
        }
      }
      if (scale_factor <= 0) scale_factor = 1.0;

      DWORD x = static_cast<DWORD>(rect.left / scale_factor);
      DWORD y = static_cast<DWORD>(rect.top / scale_factor);
      DWORD width = static_cast<DWORD>((rect.right - rect.left) / scale_factor);
      DWORD height = static_cast<DWORD>((rect.bottom - rect.top) / scale_factor);

      HKEY hKey;
      if (::RegCreateKeyExW(HKEY_CURRENT_USER, L"Software\\LocalStudyCards", 0, nullptr,
                            REG_OPTION_NON_VOLATILE, KEY_WRITE, nullptr, &hKey, nullptr) == ERROR_SUCCESS) {
        ::RegSetValueExW(hKey, L"WindowX", 0, REG_DWORD, reinterpret_cast<const BYTE*>(&x), sizeof(x));
        ::RegSetValueExW(hKey, L"WindowY", 0, REG_DWORD, reinterpret_cast<const BYTE*>(&y), sizeof(y));
        ::RegSetValueExW(hKey, L"WindowWidth", 0, REG_DWORD, reinterpret_cast<const BYTE*>(&width), sizeof(width));
        ::RegSetValueExW(hKey, L"WindowHeight", 0, REG_DWORD, reinterpret_cast<const BYTE*>(&height), sizeof(height));
        ::RegCloseKey(hKey);
      }
    }
  }

  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
