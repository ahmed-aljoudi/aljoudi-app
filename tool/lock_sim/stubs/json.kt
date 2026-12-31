@file:Suppress("unused", "UNUSED_PARAMETER")
package org.json
class JSONObject { fun getJSONArray(k: String) = JSONArray(); fun getJSONObject(i: Int) = this }
class JSONArray { fun length() = 0; fun getJSONObject(i: Int) = JSONObject(); fun getLong(i: Int) = 0L; fun optString(i: Int) = "" }
