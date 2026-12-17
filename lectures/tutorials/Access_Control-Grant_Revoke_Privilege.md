1)  Given the authorization table, write SQL to grant access rights to
    each user.

<table style="width:64%;">
<colgroup>
<col style="width: 22%" />
<col style="width: 12%" />
<col style="width: 15%" />
<col style="width: 13%" />
</colgroup>
<thead>
<tr>
<th rowspan="2">Privilege on Product Table</th>
<th colspan="3" style="text-align: center;">Users</th>
</tr>
<tr>
<th>Ali</th>
<th>John</th>
<th>Jane</th>
</tr>
</thead>
<tbody>
<tr>
<td>Read <mark>(SELECT)</mark></td>
<td>✔</td>
<td>X</td>
<td>✔</td>
</tr>
<tr>
<td>Insert</td>
<td>X</td>
<td>✔</td>
<td>✔</td>
</tr>
<tr>
<td>Modify <mark>(UPDATE)</mark></td>
<td>✔</td>
<td>X</td>
<td>✔</td>
</tr>
<tr>
<td>Delete</td>
<td>X</td>
<td>✔</td>
<td>✔</td>
</tr>
<tr>
<td>Grant</td>
<td>✔</td>
<td>X</td>
<td>✔</td>
</tr>
</tbody>
</table>

2)  Revoke the rights to read Product table from user Ali.
