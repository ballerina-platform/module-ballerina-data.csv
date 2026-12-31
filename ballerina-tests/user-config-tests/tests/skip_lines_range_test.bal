// Copyright (c) 2026, WSO2 LLC. (https://www.wso2.com).
//
// WSO2 LLC. licenses this file to you under the Apache License,
// Version 2.0 (the "License"); you may not use this file except
// in compliance with the License.
// You may obtain a copy of the License at
//
// http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing,
// software distributed under the License is distributed on an
// "AS IS" BASIS, WITHOUT WARRANTIES OR CONDITIONS OF ANY
// KIND, either express or implied. See the License for the
// specific language governing permissions and limitations
// under the License.

import ballerina/data.csv;
import ballerina/test;

// Each range is far larger than the input, so the cost of a range must not depend on its size.
const string LARGE_SKIP_RANGE = "2-2000000000";
const string SKIP_RANGE_TO_MAX_INT = "2-2147483647";
const string SKIP_RANGE_WIDER_THAN_INT = "0-2147483647";
const string SKIP_RANGE_INPUT = "a,b\n1,x\n2,y\n3,z";

type SkipRangeRow record {|
    int a;
    string b;
|};

@test:Config {groups: ["skip-lines-range"]}
function testLargeSkipLinesRangeWithParseString() returns error? {
    foreach string skipLines in [LARGE_SKIP_RANGE, SKIP_RANGE_TO_MAX_INT] {
        string[][] arrays = check csv:parseString(SKIP_RANGE_INPUT, {skipLines});
        test:assertEquals(arrays, [["1", "x"]]);
        SkipRangeRow[] records = check csv:parseString(SKIP_RANGE_INPUT, {skipLines});
        test:assertEquals(records, [{a: 1, b: "x"}]);
    }
}

@test:Config {groups: ["skip-lines-range"]}
function testLargeSkipLinesRangeWithParseBytes() returns error? {
    SkipRangeRow[] actual = check csv:parseBytes(SKIP_RANGE_INPUT.toBytes(), {skipLines: LARGE_SKIP_RANGE});
    test:assertEquals(actual, [{a: 1, b: "x"}]);
}

@test:Config {groups: ["skip-lines-range"]}
function testLargeSkipLinesRangeWithStreams() returns error? {
    stream<byte[], error?> input = [SKIP_RANGE_INPUT.toBytes()].toStream();
    SkipRangeRow[] actual = check csv:parseStream(input, {skipLines: LARGE_SKIP_RANGE});
    test:assertEquals(actual, [{a: 1, b: "x"}]);

    stream<byte[], error?> rowInput = [SKIP_RANGE_INPUT.toBytes()].toStream();
    stream<SkipRangeRow, csv:Error?> rows = check csv:parseToStream(rowInput, {skipLines: LARGE_SKIP_RANGE});
    SkipRangeRow[] streamed = check from SkipRangeRow row in rows
        select row;
    test:assertEquals(streamed, [{a: 1, b: "x"}]);
}

@test:Config {groups: ["skip-lines-range"]}
function testLargeSkipLinesRangeWithParseList() returns error? {
    string[][] input = [["1", "x"], ["2", "y"], ["3", "z"]];
    SkipRangeRow[] records = check csv:parseList(input, {customHeaders: ["a", "b"], skipLines: LARGE_SKIP_RANGE});
    test:assertEquals(records, [{a: 1, b: "x"}]);
    string[][] arrays = check csv:parseList(input, {skipLines: LARGE_SKIP_RANGE});
    test:assertEquals(arrays, [["1", "x"]]);
}

@test:Config {groups: ["skip-lines-range"]}
function testLargeSkipLinesRangeWithTransform() returns error? {
    SkipRangeRow[] input = [{a: 1, b: "x"}, {a: 2, b: "y"}, {a: 3, b: "z"}];
    SkipRangeRow[] actual = check csv:transform(input, {skipLines: LARGE_SKIP_RANGE});
    test:assertEquals(actual, [{a: 1, b: "x"}]);
}

@test:Config {groups: ["skip-lines-range"]}
function testSkipLinesRangeWiderThanInt() returns error? {
    SkipRangeRow[] actual = check csv:parseString(SKIP_RANGE_INPUT, {skipLines: SKIP_RANGE_WIDER_THAN_INT});
    test:assertEquals(actual, []);
}

@test:Config {groups: ["skip-lines-range"]}
function testSkipLinesRangeEndpoints() returns error? {
    map<int[]> expected = {
        "1-1": [2, 3],
        "2-2": [1, 3],
        "3-3": [1, 2],
        "1-2": [3],
        "2-3": [1],
        "0-0": [1, 2, 3],
        "4-9": [1, 2, 3]
    };
    foreach [string, int[]] [skipLines, remaining] in expected.entries() {
        SkipRangeRow[] parsed = check csv:parseString(SKIP_RANGE_INPUT, {skipLines});
        test:assertEquals(from SkipRangeRow row in parsed select row.a, remaining, skipLines);
        SkipRangeRow[] input = [{a: 1, b: "x"}, {a: 2, b: "y"}, {a: 3, b: "z"}];
        SkipRangeRow[] transformed = check csv:transform(input, {skipLines});
        test:assertEquals(from SkipRangeRow row in transformed select row.a, remaining, skipLines);
    }
}

@test:Config {groups: ["skip-lines-range"]}
function testInvalidSkipLinesRanges() {
    map<string> expected = {
        "3-1": "Start value must be less than or equal to end value",
        "2000000000-2": "Start value must be less than or equal to end value",
        "2147483647-0": "Start value must be less than or equal to end value",
        "2-2147483648": "Both start and end values must be integers",
        "2-b": "Both start and end values must be integers"
    };
    foreach [string, string] [skipLines, message] in expected.entries() {
        SkipRangeRow[]|csv:Error actual = csv:parseString(SKIP_RANGE_INPUT, {skipLines});
        if actual is csv:Error {
            test:assertTrue(actual.message().includes(message), skipLines + ": " + actual.message());
        } else {
            test:assertFail("Expected an error for " + skipLines);
        }
    }
}
