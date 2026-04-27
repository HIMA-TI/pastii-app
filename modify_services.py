import os
import re

dir_path = '/home/ghiffa/Documents/PASTII/hima_ti_uniku_beta/lib/features'
target_import = "import 'package:hima_ti_uniku/core/utils/error_helper.dart';\n"

for root, dirs, files in os.walk(dir_path):
    if 'services' in root:
        for file in files:
            if file.endswith('_service.dart'):
                filepath = os.path.join(root, file)
                with open(filepath, 'r') as f:
                    content = f.read()

                # Regex to match throw Exception('...$e...');
                # or throw Exception('...${e.message}...');
                new_content = re.sub(
                    r"throw Exception\(['\"][^\)]*?\$e[^\)]*?['\"]\);",
                    r"throw Exception(ErrorHelper.getFriendlyMessage(e));",
                    content
                )
                new_content = re.sub(
                    r"throw Exception\(['\"][^\)]*?\$\{e\.message\}[^\)]*?['\"]\);",
                    r"throw Exception(ErrorHelper.getFriendlyMessage(e));",
                    new_content
                )
                new_content = re.sub(
                    r"throw Exception\(['\"][^\)]*?\$\{e\.toString\(\)\}[^\)]*?['\"]\);",
                    r"throw Exception(ErrorHelper.getFriendlyMessage(e));",
                    new_content
                )
                new_content = re.sub(
                    r"throw Exception\(e\.toString\(\)\);",
                    r"throw Exception(ErrorHelper.getFriendlyMessage(e));",
                    new_content
                )
                new_content = re.sub(
                    r"throw Exception\(e\.message\);",
                    r"throw Exception(ErrorHelper.getFriendlyMessage(e));",
                    new_content
                )
                new_content = re.sub(
                    r"throw Exception\(e\);",
                    r"throw Exception(ErrorHelper.getFriendlyMessage(e));",
                    new_content
                )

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
                    print(f'Modified {filepath}')
