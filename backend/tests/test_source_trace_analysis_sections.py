from source_trace.analysis_service import build_analysis_sections


def build_report():
    return {
        "version": "6.9",
        "topic": "panel binding contract",
        "repository": "/repo",
        "options": {"max_nodes": 160},
        "summary": {"trace_nodes": 2, "trace_edges": 1},
        "plain_language_summary": {"text": "Two related nodes were found."},
        "limitations": [],
        "seeds": [{"node_id": "backend/a.py:1:function:entry"}],
        "matched_candidates": [],
        "deferred_seeds": [],
        "files": ["backend/a.py", "backend/b.py"],
        "nodes": [],
        "edges": [],
        "traversal": {
            "strategy": "shortest_path_then_relationship_evidence",
            "truncated": False,
        },
        "trace_paths": {
            "backend/a.py:1:function:entry": {
                "seed": True,
                "depth": 0,
                "predecessor_node_id": None,
                "edge": None,
                "traversal_direction": None,
            },
            "backend/b.py:10:function:execute": {
                "seed": False,
                "depth": 1,
                "predecessor_node_id": "backend/a.py:1:function:entry",
                "edge": {
                    "source": "backend/a.py:1:function:entry",
                    "target": "backend/b.py:10:function:execute",
                    "relation": "calls",
                    "confidence": "same_file_symbol",
                    "evidence": "entry calls execute",
                    "graph": "structural",
                },
                "traversal_direction": "FORWARD",
            },
        },
    }


def test_analysis_sections_include_evidence_linked_trace_paths():
    sections = build_analysis_sections(build_report())

    overview = next(section for section in sections if section["section_type"] == "overview")
    paths = [section for section in sections if section["section_type"] == "trace_paths"]

    assert overview["content"]["traversal"]["truncated"] is False
    assert len(paths) == 1
    items = paths[0]["content"]["items"]
    reached = next(item for item in items if item["node_id"].endswith("function:execute"))
    assert reached["predecessor_node_id"].endswith("function:entry")
    assert reached["edge"]["relation"] == "calls"
    assert reached["traversal_direction"] == "FORWARD"


def test_analysis_sections_remain_compatible_with_legacy_reports():
    report = build_report()
    report.pop("trace_paths")
    report.pop("traversal")

    sections = build_analysis_sections(report)

    assert not any(section["section_type"] == "trace_paths" for section in sections)
    overview = next(section for section in sections if section["section_type"] == "overview")
    assert overview["content"]["traversal"] == {}
