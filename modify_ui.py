import os
import re

changes = [
    {
        'file': 'lib/features/leaderboard/presentation/leaderboard_screen.dart',
        'replaces': [
            (r"_error = e\.toString\(\);", r"_error = ErrorHelper.getFriendlyMessage(e);")
        ]
    },
    {
        'file': 'lib/features/home/presentation/recap_detail_screen.dart',
        'replaces': [
            (r"_error = e\.toString\(\);", r"_error = ErrorHelper.getFriendlyMessage(e);")
        ]
    },
    {
        'file': 'lib/features/admin/presentation/admin_user_management_screen.dart',
        'replaces': [
            (r"Text\(e\.toString\(\)\)", r"Text(ErrorHelper.getFriendlyMessage(e))")
        ]
    },
    {
        'file': 'lib/features/home/presentation/widgets/division_selection_modal.dart',
        'replaces': [
            (r"_error = 'Gagal menyimpan pilihan: \$\{e\.toString\(\)\}';", r"_error = ErrorHelper.getFriendlyMessage(e);")
        ]
    },
    {
        'file': 'lib/features/home/presentation/recap_screen.dart',
        'replaces': [
            (r"_errorEvent = e\.toString\(\);", r"_errorEvent = ErrorHelper.getFriendlyMessage(e);"),
            (r"_errorDivision = e\.toString\(\);", r"_errorDivision = ErrorHelper.getFriendlyMessage(e);"),
            (r"_errorUser = e\.toString\(\);", r"_errorUser = ErrorHelper.getFriendlyMessage(e);")
        ]
    },
    {
        'file': 'lib/features/home/presentation/event_detail_screen.dart',
        'replaces': [
            (r"e\.toString\(\)\.replaceAll\('Exception: ', ''\)", r"ErrorHelper.getFriendlyMessage(e)"),
            (r"e\.toString\(\)\.contains", r"e.toString().contains") # dummy check just in case
        ]
    },
    {
        'file': 'lib/features/auth/presentation/login_screen.dart',
        'replaces': [
            (r"e\.toString\(\)\.replaceAll\('Exception: ', ''\)\.replaceAll\('AuthException: ', ''\)", r"ErrorHelper.getFriendlyMessage(e)")
        ]
    },
    {
        'file': 'lib/features/auth/presentation/biometric_guard_screen.dart',
        'replaces': [
            (r"_authStatus = 'Authentication Error: \$\{e\.message\}';", r"_authStatus = ErrorHelper.getFriendlyMessage(e);")
        ]
    },
    {
        'file': 'lib/features/home/presentation/manage_piket_screen.dart',
        'replaces': [
            (r"e\.toString\(\)\.contains", r"e.toString().contains") # it's fine, it's used for condition check
        ]
    }
]

target_import = "import 'package:hima_ti_uniku/core/utils/error_helper.dart';\n"
base_dir = '/home/ghiffa/Documents/PASTII/hima_ti_uniku_beta'

for change in changes:
    filepath = os.path.join(base_dir, change['file'])
    if not os.path.exists(filepath):
        continue
    with open(filepath, 'r') as f:
        content = f.read()
    
    new_content = content
    for old, new in change['replaces']:
        new_content = re.sub(old, new, new_content)
    
    if new_content != content:
        if "error_helper.dart" not in new_content:
            lines = new_content.split('\n')
            for i, line in enumerate(lines):
                if line.startswith('import '):
                    lines.insert(i, target_import.strip())
                    break
            new_content = '\n'.join(lines)
            
        with open(filepath, 'w') as f:
            f.write(new_content)
        print(f'Modified UI {filepath}')

