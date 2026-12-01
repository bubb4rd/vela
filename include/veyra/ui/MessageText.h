#pragma once
// Engine and library messages, which are std::wstring, as text for the interface.
#include <QString>
#include <string>

namespace veyra::ui {

inline QString messageText(const QString& text) { return text; }
inline QString messageText(const std::wstring& text) { return QString::fromStdWString(text); }

} // namespace veyra::ui
