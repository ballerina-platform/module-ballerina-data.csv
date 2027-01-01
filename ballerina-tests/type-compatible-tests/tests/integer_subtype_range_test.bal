// Copyright (c) 2027, WSO2 LLC. (https://www.wso2.com).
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

// The low 32 bits of these values are 1 or 0, which are in the range of every integer subtype.
final readonly & string[] valuesWiderThan32Bits = ["4294967297", "-4294967295", "4294967296", "9223372032559808513"];

type ByteRow record {|
    byte a;
|};

type Signed8Row record {|
    int:Signed8 a;
|};

@test:Config {groups: ["integer-subtype-range"]}
function testByteRejectsValuesWiderThan32Bits() {
    foreach string value in valuesWiderThan32Bits {
        byte[][]|csv:Error rows = csv:parseString(string `a${"\n"}${value}`);
        assertCastError(rows, value, "byte");
    }
}

@test:Config {groups: ["integer-subtype-range"]}
function testSigned8RejectsValuesWiderThan32Bits() {
    foreach string value in valuesWiderThan32Bits {
        int:Signed8[][]|csv:Error rows = csv:parseString(string `a${"\n"}${value}`);
        assertCastError(rows, value, "lang.int:Signed8");
    }
}

@test:Config {groups: ["integer-subtype-range"]}
function testSigned16RejectsValuesWiderThan32Bits() {
    foreach string value in valuesWiderThan32Bits {
        int:Signed16[][]|csv:Error rows = csv:parseString(string `a${"\n"}${value}`);
        assertCastError(rows, value, "lang.int:Signed16");
    }
}

@test:Config {groups: ["integer-subtype-range"]}
function testUnsigned8RejectsValuesWiderThan32Bits() {
    foreach string value in valuesWiderThan32Bits {
        int:Unsigned8[][]|csv:Error rows = csv:parseString(string `a${"\n"}${value}`);
        assertCastError(rows, value, "lang.int:Unsigned8");
    }
}

@test:Config {groups: ["integer-subtype-range"]}
function testUnsigned16RejectsValuesWiderThan32Bits() {
    foreach string value in valuesWiderThan32Bits {
        int:Unsigned16[][]|csv:Error rows = csv:parseString(string `a${"\n"}${value}`);
        assertCastError(rows, value, "lang.int:Unsigned16");
    }
}

@test:Config {groups: ["integer-subtype-range"]}
function testOtherApisRejectValuesWiderThan32Bits() {
    string value = "4294967297";
    string input = string `a${"\n"}${value}`;

    ByteRow[]|csv:Error fromString = csv:parseString(input);
    assertCastError(fromString, value, "byte");

    Signed8Row[]|csv:Error fromBytes = csv:parseBytes(input.toBytes());
    assertCastError(fromBytes, value, "lang.int:Signed8");

    ByteRow[]|csv:Error fromStream = csv:parseStream([input.toBytes()].toStream());
    assertCastError(fromStream, value, "byte", "Error occurred while reading the stream: ");

    ByteRow[]|csv:Error fromList = csv:parseList([[value]], {customHeaders: ["a"]});
    if fromList is csv:Error {
        test:assertEquals(fromList.message(), string `no mapping type found for value '${value}' in key 'a'`);
    } else {
        test:assertFail(string `expected an error, found ${fromList.toString()}`);
    }
}

@test:Config {groups: ["integer-subtype-range"]}
function testUnionUsesMemberThatCanHoldTheValue() returns error? {
    (byte|int)[][] rows = check csv:parseString("a\n4294967297\n255");
    test:assertEquals(rows, [[4294967297], [255]]);
}

@test:Config {groups: ["integer-subtype-range"]}
function testIntegerSubtypeRangeEndpoints() returns error? {
    byte[][] bytes = check csv:parseString("a\n0\n255");
    test:assertEquals(bytes, [[0], [255]]);
    int:Signed8[][] signed8 = check csv:parseString("a\n-128\n127");
    test:assertEquals(signed8, [[-128], [127]]);
    int:Signed16[][] signed16 = check csv:parseString("a\n-32768\n32767");
    test:assertEquals(signed16, [[-32768], [32767]]);
    int:Unsigned8[][] unsigned8 = check csv:parseString("a\n0\n255");
    test:assertEquals(unsigned8, [[0], [255]]);
    int:Unsigned16[][] unsigned16 = check csv:parseString("a\n0\n65535");
    test:assertEquals(unsigned16, [[0], [65535]]);

    foreach string value in ["-1", "256"] {
        byte[][]|csv:Error byteRows = csv:parseString(string `a${"\n"}${value}`);
        assertCastError(byteRows, value, "byte");
        int:Unsigned8[][]|csv:Error unsigned8Rows = csv:parseString(string `a${"\n"}${value}`);
        assertCastError(unsigned8Rows, value, "lang.int:Unsigned8");
    }
    foreach string value in ["-129", "128"] {
        int:Signed8[][]|csv:Error signed8Rows = csv:parseString(string `a${"\n"}${value}`);
        assertCastError(signed8Rows, value, "lang.int:Signed8");
    }
    foreach string value in ["-32769", "32768"] {
        int:Signed16[][]|csv:Error signed16Rows = csv:parseString(string `a${"\n"}${value}`);
        assertCastError(signed16Rows, value, "lang.int:Signed16");
    }
    foreach string value in ["-1", "65536"] {
        int:Unsigned16[][]|csv:Error unsigned16Rows = csv:parseString(string `a${"\n"}${value}`);
        assertCastError(unsigned16Rows, value, "lang.int:Unsigned16");
    }
}

isolated function assertCastError(anydata|csv:Error result, string value, string typeName, string prefix = "") {
    if result is csv:Error {
        test:assertEquals(result.message(), string `${prefix}value '${value}' cannot be cast into '${typeName}'`);
    } else {
        test:assertFail(string `expected an error for '${value}' as '${typeName}', found ${result.toString()}`);
    }
}
