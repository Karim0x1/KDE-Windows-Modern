/*
 * SPDX-FileCopyrightText: 2026 Windows Modern contributors
 * SPDX-License-Identifier: GPL-2.0-or-later
 */
#pragma once

#include <KDecoration3/DecorationShadow>

#include <memory>

namespace WindowsModern
{
// Windows 10's window shadow (active or inactive), shared by every window.
std::shared_ptr<KDecoration3::DecorationShadow> windowShadow(bool active);
}
