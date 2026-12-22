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

@test:Config {groups: ["line-terminator"]}
function testCrLfOnlyPreservesBareLineFeed() returns error? {
    string[][] actual = check csv:parseString("first,second\r\na,b\nc", {lineTerminator: csv:CRLF});
    test:assertEquals(actual, [["a", "b\nc"]]);
}

@test:Config {groups: ["line-terminator"]}
function testCrLfOnlyPreservesBareLineFeedWithoutHeaders() returns error? {
    string[][] actual = check csv:parseString("a,b\nc", {header: (), lineTerminator: csv:CRLF});
    test:assertEquals(actual, [["a", "b\nc"]]);
}

@test:Config {groups: ["line-terminator"]}
function testCrLfOnlyPreservesBareLineFeedInHeaders() returns error? {
    string[][] actual = check csv:parseString("first,second\ncontinued\r\na,b", {
                                                                                    lineTerminator: csv:CRLF,
                                                                                    outputWithHeaders: true
                                                                                });
    test:assertEquals(actual, [["first", "second\ncontinued"], ["a", "b"]]);
}

@test:Config {groups: ["line-terminator"]}
function testCrLfOnlyArrayPreservesBareLineFeed() returns error? {
    string[][] actual = check csv:parseString("a,b\nc", {header: (), lineTerminator: [csv:CRLF]});
    test:assertEquals(actual, [["a", "b\nc"]]);
}

@test:Config {groups: ["line-terminator"]}
function testCrLfOnlySeparatesCrLfRecords() returns error? {
    string[][] actual = check csv:parseString("first,second\r\na,b\r\nc,d", {lineTerminator: csv:CRLF});
    test:assertEquals(actual, [["a", "b"], ["c", "d"]]);
}

@test:Config {groups: ["line-terminator"]}
function testLfOnlySeparatesLfRecords() returns error? {
    string[][] actual = check csv:parseString("first,second\na,b\nc,d", {lineTerminator: csv:LF});
    test:assertEquals(actual, [["a", "b"], ["c", "d"]]);
}

@test:Config {groups: ["line-terminator"]}
function testLineTerminatorArrayOrder() returns error? {
    string input = "a,b\nc,d\r\ne,f";
    string[][] expected = [["a", "b"], ["c", "d"], ["e", "f"]];
    string[][] crLfFirst = check csv:parseString(input, {header: (), lineTerminator: [csv:CRLF, csv:LF]});
    string[][] lfFirst = check csv:parseString(input, {header: (), lineTerminator: [csv:LF, csv:CRLF]});
    test:assertEquals(crLfFirst, expected);
    test:assertEquals(lfFirst, expected);
}

@test:Config {groups: ["line-terminator"]}
function testCrLfOnlyPreservesQuotedLineFeed() returns error? {
    string[][] actual = check csv:parseString("first,second\r\na,\"b\nc\"", {lineTerminator: csv:CRLF});
    test:assertEquals(actual, [["a", "b\nc"]]);
}

@test:Config {groups: ["line-terminator"]}
function testCrLfOnlyPreservesBareLineFeedInBytes() returns error? {
    byte[] input = string:toBytes("first,second\r\na,b\nc");
    string[][] actual = check csv:parseBytes(input, {lineTerminator: csv:CRLF});
    test:assertEquals(actual, [["a", "b\nc"]]);
}

@test:Config {groups: ["line-terminator"]}
function testCrLfOnlyFailSafeDoesNotReplayAcceptedRecords() returns error? {
    string input = "a\nb\nc,1\r\nbad,\\q\r\ngood,2";
    csv:ParseOptions options = {header: (), lineTerminator: csv:CRLF, failSafe: {enableConsoleLogs: false}};
    string[][] actual = check csv:parseString(input, options);
    test:assertEquals(actual, [["a\nb\nc", "1"], ["good", "2"]]);
}

@test:Config {groups: ["line-terminator"]}
function testCrLfOnlyFailSafeSkipsWholeMalformedRecord() returns error? {
    string input = "bad,\\q\nfragment,1\r\ngood,2";
    csv:ParseOptions options = {header: (), lineTerminator: csv:CRLF, failSafe: {enableConsoleLogs: false}};
    string[][] actual = check csv:parseString(input, options);
    test:assertEquals(actual, [["good", "2"]]);
}

@test:Config {groups: ["line-terminator"]}
function testCrLfOnlyErrorLocationCountsRecordsNotLineFeeds() {
    string[][]|csv:Error actual = csv:parseString("a,b\nc\r\nx,\\q", {lineTerminator: csv:CRLF});
    if actual is csv:Error {
        test:assertTrue(actual.message().includes("line: '2'"), actual.message());
    } else {
        test:assertFail("Expected an error for the invalid escape");
    }
}

@test:Config {groups: ["line-terminator"]}
function testCrLfOnlyHeaderAfterSkippedCrLfLineKeepsBareLineFeed() returns error? {
    string[][] actual = check csv:parseString("ignored\r\n\nfirst,second\r\na,b", {header: 1, lineTerminator: csv:CRLF});
    test:assertEquals(actual, [["a", "b"]]);
}

@test:Config {groups: ["line-terminator"]}
function testCrLfOnlyBareLineFeedAfterCrLfIsNotRecordBoundary() returns error? {
    string[][] actual = check csv:parseString("a,b\r\n\nc,d\r\ne,f", {header: (), lineTerminator: csv:CRLF});
    test:assertEquals(actual, [["a", "b"], ["c", "d"], ["e", "f"]]);
}

@test:Config {groups: ["line-terminator"]}
function testCrLfOnlyTrimsLeadingAndTrailingBareLineFeedInUnquotedFields() returns error? {
    // A bare line feed is field content, but unquoted values are trimmed like any other whitespace.
    string[][] actual = check csv:parseString("a,\nb,c\r\nd,e,f", {header: (), lineTerminator: csv:CRLF});
    test:assertEquals(actual, [["a", "b", "c"], ["d", "e", "f"]]);
}

@test:Config {groups: ["line-terminator"]}
function testCrLfOnlyKeepsLeadingAndTrailingBareLineFeedInQuotedFields() returns error? {
    string[][] actual = check csv:parseString("\"\na\",\"b\n\"\r\nc,d", {header: (), lineTerminator: csv:CRLF});
    test:assertEquals(actual, [["\na", "b\n"], ["c", "d"]]);
}

@test:Config {groups: ["line-terminator"]}
function testCrLfOnlyFailSafeRecoveryCountsCrLfSplitAcrossReads() returns error? {
    // The parser reads 1024 characters at a time, so the first CR ends one read and its LF starts the next.
    string first = "";
    foreach int i in 0 ..< 1023 {
        first += "a";
    }
    string input = first + "\r\nbad,\\q\r\ngood,2\r\ntail,3";
    csv:ParseOptions options = {header: (), lineTerminator: csv:CRLF, failSafe: {enableConsoleLogs: false}};
    string[][] actual = check csv:parseString(input, options);
    test:assertEquals(actual, [[first], ["good", "2"], ["tail", "3"]]);
}

@test:Config {groups: ["line-terminator"]}
function testCrLfOnlyPreservesQuotedCarriageReturns() returns error? {
    string input = "a,b\r\n\"x\ry\",\"p\r\nq\"\r\nc,d";
    string[][] actual = check csv:parseString(input, {lineTerminator: csv:CRLF});
    test:assertEquals(actual, [["x\ry", "p\r\nq"], ["c", "d"]]);
}
