from tools.source_topic_trace import SourceEdge, TopicTracer


def build_tracer(tmp_path):
    tracer = TopicTracer(tmp_path)
    seed = tracer._add_node("backend/entry.py", 1, "function", "entry")
    strong = tracer._add_node("backend/service.py", 10, "function", "strong_target")
    weak = tracer._add_node("backend/notes.py", 20, "function", "weak_target")
    return tracer, seed, strong, weak


def test_traversal_prefers_execution_edges_and_records_exact_path(tmp_path):
    tracer, seed, strong, weak = build_tracer(tmp_path)
    tracer._add_edge(seed, weak, "references", "textual_match", "weak textual relation")
    tracer._add_edge(seed, strong, "calls", "same_file_symbol", "entry calls strong_target")

    selected, depths, paths, truncated, omitted = tracer._traverse_graph(
        {seed},
        {"backend"},
        {"calls", "references"},
        depth=2,
        max_nodes=2,
    )

    assert selected == {seed, strong}
    assert depths[strong] == 1
    assert paths[strong]["predecessor_node_id"] == seed
    assert paths[strong]["edge"]["relation"] == "calls"
    assert paths[strong]["traversal_direction"] == "FORWARD"
    assert truncated is True
    assert omitted == 1


def test_traversal_records_reverse_direction_without_reversing_edge_evidence(tmp_path):
    tracer, seed, target, _ = build_tracer(tmp_path)
    tracer._add_edge(target, seed, "calls", "same_file_symbol", "target calls entry")

    selected, depths, paths, truncated, omitted = tracer._traverse_graph(
        {seed},
        {"backend"},
        {"calls"},
        depth=1,
        max_nodes=2,
    )

    assert target in selected
    assert depths[target] == 1
    assert paths[target]["traversal_direction"] == "REVERSE"
    assert paths[target]["edge"]["source"] == target
    assert paths[target]["edge"]["target"] == seed
    assert truncated is False
    assert omitted == 0


def test_exact_node_limit_is_not_reported_as_truncation(tmp_path):
    tracer, seed, target, _ = build_tracer(tmp_path)
    tracer._add_edge(seed, target, "calls", "same_file_symbol", "entry calls target")

    selected, _, _, truncated, omitted = tracer._traverse_graph(
        {seed},
        {"backend"},
        {"calls"},
        depth=1,
        max_nodes=2,
    )

    assert selected == {seed, target}
    assert len(selected) == 2
    assert truncated is False
    assert omitted == 0


def test_traversal_counts_distinct_omitted_candidates_at_node_limit(tmp_path):
    tracer, seed, first, second = build_tracer(tmp_path)
    tracer._add_edge(seed, first, "calls", "same_file_symbol", "entry calls first")
    tracer._add_edge(seed, second, "imports", "resolved_path", "entry imports second")

    selected, _, _, truncated, omitted = tracer._traverse_graph(
        {seed},
        {"backend"},
        {"calls", "imports"},
        depth=1,
        max_nodes=2,
    )

    assert len(selected) == 2
    assert truncated is True
    assert omitted == 1
