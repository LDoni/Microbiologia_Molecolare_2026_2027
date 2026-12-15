#!/usr/bin/env python3
"""Exercise the two LAB04 classroom interfaces using temporary output paths.

No R, Quarto, external database or biological analysis is required. The tests
check which samples are returned, frozen reports, failure cleanup and file
preservation, including a destination created while a command is running.
"""
from __future__ import annotations

import csv
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
BIN = Path("tools/classroom-replay/student-bin")
MANIFEST = Path("tools/classroom-replay/fixtures/lab04/manifest.json")


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def rows(path, delimiter=","):
    with path.open(encoding="utf-8", newline="") as handle:
        return list(csv.DictReader(handle, delimiter=delimiter))


class AnnotationInterfaces(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.manifest = json.loads((ROOT / MANIFEST).read_text())
        cls.samples = {sample["sample_id"]: sample for sample in cls.manifest["samples"]}

    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory(prefix="lab04-annotation-test-")
        self.addCleanup(self.temporary.cleanup)
        self.temp = Path(self.temporary.name)

    def invoke(self, tool, input_path=None, output_path=None, *, extra=(), root=ROOT, duration="0", success=True):
        command = [str(root / BIN / tool)]
        if input_path is not None:
            command += ["-i", str(input_path)]
        if output_path is not None:
            command += ["-o", str(output_path)]
        command += list(extra)
        process = subprocess.run(command, cwd=root, text=True, capture_output=True,
                                 timeout=15, env={**os.environ, "CLASSROOM_REPLAY_DURATION": duration})
        if success:
            self.assertEqual(process.returncode, 0, process.stdout + process.stderr)
        else:
            self.assertNotEqual(process.returncode, 0, process.stdout + process.stderr)
            if output_path is not None:
                self.assertFalse(output_path.exists(), "Failed command produced an output directory")
            self.assertFalse(list(self.temp.rglob("*.lab04-*")), "Failed command left a staging directory")
        return process

    def sample(self, sample_id, root=ROOT):
        return root / self.samples[sample_id]["input"]

    def clone_inputs_and_tools(self):
        clone = self.temp / "project copy"
        shutil.copytree(ROOT / "tools/classroom-replay", clone / "tools/classroom-replay",
                        ignore=shutil.ignore_patterns("__pycache__", "*.pyc"))
        paths = {source["path"] for source in self.manifest["source_tables"]}
        paths.update(sample["input"] for sample in self.samples.values())
        for name in paths:
            destination = clone / name
            destination.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(ROOT / name, destination)
        return clone

    def test_complete_panels_match_canonical_case(self):
        cases = [("phage-annotate", "phages", "referto_genomi.csv", ["PA", "PB", "PC"]),
                 ("defense-scan", "bacteria", "difese_ospiti.csv", ["B01", "B02", "B03", "B04"])]
        for tool, directory, summary, ids in cases:
            with self.subTest(tool=tool):
                out = self.temp / directory
                self.invoke(tool, ROOT / "materials/lab04/genomes" / directory, out)
                self.assertEqual((out / summary).read_bytes(),
                                 (ROOT / "materials/lab04/caso" / summary).read_bytes())
                metadata = json.loads((out / "provenance.json").read_text())
                self.assertIs(metadata["analysis_executed"], False)
                self.assertEqual(metadata["sample_ids"], ids)
                self.assertEqual(metadata["tool"], tool)
                extra = out / "phage_functional_summary.csv"
                if tool == "phage-annotate":
                    self.assertEqual(extra.read_bytes(), (ROOT / "materials/lab04/caso" / extra.name).read_bytes())
                    self.assertIn(extra.name, metadata["output_sha256"])
                    self.assertFalse(metadata["independent_example"]["derived_from_inputs"])
                else:
                    self.assertFalse(extra.exists())
                for filename, checksum in metadata["output_sha256"].items():
                    self.assertEqual(sha(out / filename), checksum)
                annotation = rows(out / "annotation.tsv", "\t")
                self.assertEqual({row["sample_id"] for row in annotation}, set(ids))
                self.assertIn("Scrittura dei referti", (out / "run.log").read_text())

    def test_single_renamed_input_and_paths_with_spaces(self):
        copied = self.temp / "input con spazi.fna"
        shutil.copyfile(self.sample("PB"), copied)
        original_hash = sha(copied)
        out = self.temp / "risultati fago"
        self.invoke("phage-annotate", copied, out)
        sample = self.samples["PB"]
        for filename in sample["prepared_files"]:
            self.assertEqual((out / filename).read_bytes(),
                             (ROOT / sample["prepared_dir"] / filename).read_bytes())
        self.assertEqual(sha(copied), original_hash)

    def test_subset_is_ordered_by_manifest_not_filenames(self):
        inputs = self.temp / "subset"
        inputs.mkdir()
        shutil.copyfile(self.sample("B02"), inputs / "first.fasta")
        shutil.copyfile(self.sample("B01"), inputs / "last.fasta")
        out = self.temp / "subset result"
        self.invoke("defense-scan", inputs, out)
        self.assertEqual([row["isolato"] for row in rows(out / "difese_ospiti.csv")], ["B01", "B02"])
        self.assertEqual([row["isolato"] for row in rows(out / "defense_systems.tsv", "\t")], ["B02"])

    def test_B01_keeps_header_only_defense_hits_and_zero_summary(self):
        out = self.temp / "B01"
        self.invoke("defense-scan", self.sample("B01"), out)
        self.assertEqual(rows(out / "defense_systems.tsv", "\t"), [])
        self.assertTrue((out / "defense_systems.tsv").read_text().startswith("isolato\t"))
        self.assertEqual(rows(out / "difese_ospiti.csv"), [
            {"isolato": "B01", "CRISPR_Cas": "0", "restrizione_modificazione": "0"}])

    def test_altered_and_unknown_FASTA_are_rejected(self):
        changed = self.temp / "PA.fasta"
        source = self.sample("PA").read_text()
        at = source.index("\n") + 1
        changed.write_text(source[:at] + ("A" if source[at] != "A" else "C") + source[at+1:])
        unknown = self.temp / "unknown.fasta"
        unknown.write_text(">unknown\nACGT\n")
        for file in (changed, unknown):
            with self.subTest(file=file.name):
                self.invoke("phage-annotate", file, self.temp / "out", success=False)

    def test_missing_empty_and_non_file_inputs(self):
        empty = self.temp / "empty"
        empty.mkdir()
        subdirectory = self.temp / "with-subdir"
        (subdirectory / "nested").mkdir(parents=True)
        for path in (self.temp / "missing", empty, subdirectory):
            with self.subTest(path=path.name):
                self.invoke("defense-scan", path, self.temp / "out", success=False)

    def test_mixed_and_duplicate_inputs_are_rejected_as_whole(self):
        mixed = self.temp / "mixed"
        mixed.mkdir()
        shutil.copyfile(self.sample("PA"), mixed / "phage.fasta")
        shutil.copyfile(self.sample("B02"), mixed / "bacterium.fasta")
        self.invoke("phage-annotate", mixed, self.temp / "out", success=False)
        duplicates = self.temp / "duplicates"
        duplicates.mkdir()
        for name in ("one.fasta", "two.fasta"):
            shutil.copyfile(self.sample("PA"), duplicates / name)
        self.invoke("phage-annotate", duplicates, self.temp / "out", success=False)

    def test_wrong_kind_and_additional_unregistered_file(self):
        self.invoke("phage-annotate", self.sample("B03"), self.temp / "out", success=False)
        inputs = self.temp / "unexpected"
        inputs.mkdir()
        shutil.copyfile(self.sample("PA"), inputs / "PA.fasta")
        (inputs / "notes.txt").write_text("Unregistered file\n")
        self.invoke("phage-annotate", inputs, self.temp / "out", success=False)

    def test_existing_directory_file_and_symlinks_are_untouched(self):
        empty = self.temp / "empty output"
        empty.mkdir()
        file = self.temp / "existing.txt"
        file.write_text("Keep this\n")
        link = self.temp / "linked"
        link.symlink_to(empty, target_is_directory=True)
        dangling = self.temp / "dangling"
        dangling.symlink_to(self.temp / "no target")
        for out in (empty, file, link, dangling):
            with self.subTest(output=out.name):
                process = subprocess.run([str(ROOT / BIN / "phage-annotate"), "-i", str(self.sample("PA")), "-o", str(out)],
                                         cwd=ROOT, text=True, capture_output=True, timeout=10,
                                         env={**os.environ, "CLASSROOM_REPLAY_DURATION": "0"})
                self.assertNotEqual(process.returncode, 0)
                self.assertTrue(os.path.lexists(out))
        self.assertEqual(list(empty.iterdir()), [])
        self.assertEqual(file.read_text(), "Keep this\n")
        self.assertTrue(link.is_symlink() and dangling.is_symlink())

    def test_input_directory_is_not_an_output_destination(self):
        inputs = self.temp / "genomes"
        inputs.mkdir()
        shutil.copyfile(self.sample("PA"), inputs / "PA.fasta")
        self.invoke("phage-annotate", inputs, inputs / "result", success=False)
        self.assertEqual([p.name for p in inputs.iterdir()], ["PA.fasta"])

    def test_materials_and_fixture_directories_are_protected(self):
        clone = self.clone_inputs_and_tools()
        for parent in (clone / "materials/lab04", clone / "tools/classroom-replay/fixtures/lab04"):
            with self.subTest(parent=parent.name):
                self.invoke("phage-annotate", self.sample("PA", clone), parent / "out", root=clone, success=False)

    def test_missing_output_parent_and_invalid_duration_leave_no_files(self):
        self.invoke("phage-annotate", self.sample("PA"), self.temp / "missing parent/out", success=False)
        for duration in ("nan", "inf", "-1", "241", "not-a-number"):
            with self.subTest(duration=duration):
                self.invoke("phage-annotate", self.sample("PA"), self.temp / "out", duration=duration, success=False)

    def test_changed_prepared_result_is_detected_before_writing(self):
        clone = self.clone_inputs_and_tools()
        fixture = clone / self.samples["PA"]["prepared_dir"] / "referto_genomi.csv"
        fixture.write_text(fixture.read_text().replace("rilevato", "non_rilevato"))
        self.invoke("phage-annotate", self.sample("PA", clone), self.temp / "out", root=clone, success=False)

    def test_changed_source_table_is_detected_before_writing(self):
        clone = self.clone_inputs_and_tools()
        source = clone / self.manifest["source_tables"][0]["path"]
        source.write_bytes(source.read_bytes() + b"\n")
        self.invoke("defense-scan", self.sample("B02", clone), self.temp / "out", root=clone, success=False)

    def test_help_version_and_unknown_option(self):
        for tool in ("phage-annotate", "defense-scan"):
            for option in ("--help", "--version"):
                with self.subTest(tool=tool, option=option):
                    process = self.invoke(tool, extra=[option], duration="not-used")
                    self.assertIn("corso", process.stdout)
            process = self.invoke(tool, self.sample("PA"), self.temp / "out", extra=["--invented"], success=False)
            self.assertIn("--invented", process.stderr)

    def test_destination_created_during_run_is_preserved(self):
        out = self.temp / "concurrent output"
        command = [str(ROOT / BIN / "phage-annotate"), "-i", str(self.sample("PA")), "-o", str(out)]
        with subprocess.Popen(command, cwd=ROOT, text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                              env={**os.environ, "CLASSROOM_REPLAY_DURATION": "0.8"}) as process:
            first = process.stdout.readline()
            self.assertIn("phage-annotate", first)
            out.mkdir()
            marker = out / "keep.txt"
            marker.write_text("Other writer\n")
            stdout, stderr = process.communicate(timeout=10)
            self.assertNotEqual(process.returncode, 0, stdout + stderr)
            self.assertEqual(marker.read_text(), "Other writer\n")
            self.assertEqual([p.name for p in out.iterdir()], ["keep.txt"])
            self.assertFalse(list(self.temp.glob(".*.lab04-*")))


if __name__ == "__main__":
    unittest.main(verbosity=2)
