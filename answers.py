"""Runs the programs that the official generator makes for some seeds, and writes what each does.

usage: answers.py FUZZER FIRST LAST ANSWERS

FUZZER is the official `x64_fuzz`. For each seed from FIRST to LAST, the file ANSWERS gets the first 8 bytes of the SHA-256
of what the program prints, and then a byte with its exit status as a shell gives it. This fails, and names the seeds, if
the official interpreter says something else of any program.
"""

import hashlib
import multiprocessing
import os
import pathlib
import subprocess
import sys
import tempfile

# All programs that end do so in less than one, but this computer may be busy.
SECONDS = 60


def describe(pid):
    """Says what the threads of a process do."""
    texts = [pathlib.Path("/proc", str(pid), "status").read_text()]
    for task in pathlib.Path("/proc", str(pid), "task").iterdir():
        texts.append(f"{task.name}: {(task / 'stat').read_text().split()[2]} {(task / 'syscall').read_text()}")
    return "\n".join(texts)


def answer(task):
    """Gives the seed, its answer, and whether the interpreter agrees."""
    fuzzer, seed = task
    with tempfile.TemporaryDirectory() as folder:
        program, expected = (pathlib.Path(folder, name) for name in ("program", "expected"))
        subprocess.run([fuzzer, str(seed), program, expected], check=True)
        program.chmod(0o755)
        with subprocess.Popen([program], stdin=subprocess.DEVNULL, stdout=subprocess.PIPE) as run:
            try:
                output, _ = run.communicate(timeout=SECONDS)
            except subprocess.TimeoutExpired as error:
                print(f"seed {seed} still runs after {SECONDS} s, and has printed {len(error.stdout or b'')} bytes\n{describe(run.pid)}", flush=True)
                run.kill()
                output, _ = run.communicate()
        # Python gives the signal that ended a program as a negative number.
        status = run.returncode if run.returncode >= 0 else 128 - run.returncode
        is_same = expected.read_bytes() == output + b"%d\n" % status
    return seed, hashlib.sha256(output).digest()[:8] + bytes([status]), is_same


def main():
    fuzzer, first, last, answers = sys.argv[1:]
    seeds = range(int(first), int(last) + 1)
    different = []
    with multiprocessing.Pool(os.cpu_count()) as pool, open(answers, "wb") as out:
        for seed, bytes_of_seed, is_same in pool.imap(answer, ((fuzzer, seed) for seed in seeds), chunksize=16):
            out.write(bytes_of_seed)
            if not is_same:
                different.append(seed)
            if seed % 5000 == 0:
                print(f"up to {seed}: {len(different)} differ", flush=True)
    print(f"{len(seeds)} seeds, and {len(different)} differ: {different[:100]}")
    if different:
        sys.exit(1)


if __name__ == "__main__":
    main()
