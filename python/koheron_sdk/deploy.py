"""Deploy a stable snapshot even if a concurrent build replaces the ZIP."""
import argparse
from pathlib import Path
from tempfile import TemporaryDirectory

from koheron import management


def deploy(host, archive, name=None, timeout=None, format='text'):
    # koheron 1.0.0 opens the archive separately for validation and upload.
    try:
        with TemporaryDirectory() as directory:
            archive = Path(archive)
            with archive.open('rb') as source:
                payload = source.read(management.MAX_UPLOAD + 1)
            if len(payload) > management.MAX_UPLOAD:
                raise ValueError('Instrument ZIP exceeds the V1 API upload limit of 20 MiB')
            snapshot = Path(directory) / archive.name
            snapshot.write_bytes(payload)
            return management.execute('deploy', host, archive=snapshot, name=name,
                                      timeout=timeout, format=format)
    except (OSError, ValueError) as error:
        management.emit({'schema_version': 1, 'ok': False,
                         'error': {'code': 'invalid_input', 'message': str(error)}}, format)
        return 1


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--host', required=True)
    parser.add_argument('--timeout', type=float)
    parser.add_argument('--format', choices=('text', 'json'), default='text')
    parser.add_argument('archive', type=Path)
    parser.add_argument('--name')
    raise SystemExit(deploy(**vars(parser.parse_args())))
