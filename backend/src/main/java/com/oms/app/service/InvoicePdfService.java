package com.oms.app.service;

import org.springframework.stereotype.Service;

import java.io.ByteArrayOutputStream;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

/**
 * Generates clean, valid PDF 1.4 documents for OMS billing invoices without requiring
 * external PDF libraries.
 */
@Service
public class InvoicePdfService {

    public byte[] generateInvoicePdf(Map<String, Object> invoice) {
        List<String> lines = new ArrayList<>();
        lines.add("OFFICE MANAGEMENT SYSTEM (OMS)");
        lines.add("SUBSCRIPTION & SEAT BILLING INVOICE");
        lines.add("----------------------------------------------------------------------");
        lines.add("Invoice Number     : " + str(invoice.get("invoice_number")));
        lines.add("Status             : " + str(invoice.get("status")));
        lines.add("Organization       : " + str(invoice.get("organization_name")));
        lines.add("Subscription Plan  : " + str(invoice.get("plan_name")));
        lines.add("Billing Period     : " + str(invoice.get("billing_period")));
        lines.add("Seats Purchased    : " + str(invoice.get("seats_purchased")));
        lines.add("----------------------------------------------------------------------");
        lines.add("Issued Date        : " + formatDate(invoice.get("issued_at")));
        lines.add("Due Date           : " + formatDate(invoice.get("due_date")));
        lines.add("Paid Date          : " + formatDate(invoice.get("paid_at")));
        lines.add("----------------------------------------------------------------------");
        lines.add("Amount Due / Paid  : " + str(invoice.get("currency")) + " " + str(invoice.get("amount")));
        lines.add("Payment Method     : " + str(invoice.get("payment_method_label")));
        lines.add("Payment Reference  : " + str(invoice.get("payment_reference")));
        lines.add("Notes              : " + str(invoice.get("notes")));
        lines.add("----------------------------------------------------------------------");
        lines.add("Thank you for using Office Management System.");
        lines.add("This is a system-generated billing invoice.");

        return buildSimplePdf(lines);
    }

    private byte[] buildSimplePdf(List<String> lines) {
        StringBuilder stream = new StringBuilder();
        stream.append("BT\n");
        stream.append("/F1 15 Tf\n");
        stream.append("50 760 Td\n");
        stream.append("(").append(escapePdf(lines.get(0))).append(") Tj\n");

        stream.append("/F1 11 Tf\n");
        stream.append("0 -20 Td\n");
        stream.append("(").append(escapePdf(lines.get(1))).append(") Tj\n");

        stream.append("/F2 10 Tf\n");
        for (int i = 2; i < lines.size(); i++) {
            stream.append("0 -18 Td\n");
            stream.append("(").append(escapePdf(lines.get(i))).append(") Tj\n");
        }
        stream.append("ET\n");

        byte[] streamBytes = stream.toString().getBytes(StandardCharsets.US_ASCII);

        List<byte[]> objects = new ArrayList<>();
        objects.add("1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n".getBytes(StandardCharsets.US_ASCII));
        objects.add("2 0 obj\n<< /Type /Pages /Kids [3 0 R] /Count 1 >>\nendobj\n".getBytes(StandardCharsets.US_ASCII));
        objects.add("3 0 obj\n<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Contents 4 0 R /Resources << /Font << /F1 5 0 R /F2 6 0 R >> >> >>\nendobj\n"
                .getBytes(StandardCharsets.US_ASCII));

        ByteArrayOutputStream contentObj = new ByteArrayOutputStream();
        contentObj.writeBytes(("4 0 obj\n<< /Length " + streamBytes.length + " >>\nstream\n").getBytes(StandardCharsets.US_ASCII));
        contentObj.writeBytes(streamBytes);
        contentObj.writeBytes("endstream\nendobj\n".getBytes(StandardCharsets.US_ASCII));
        objects.add(contentObj.toByteArray());

        objects.add("5 0 obj\n<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold >>\nendobj\n".getBytes(StandardCharsets.US_ASCII));
        objects.add("6 0 obj\n<< /Type /Font /Subtype /Type1 /BaseFont /Courier >>\nendobj\n".getBytes(StandardCharsets.US_ASCII));

        ByteArrayOutputStream out = new ByteArrayOutputStream();
        out.writeBytes("%PDF-1.4\n".getBytes(StandardCharsets.US_ASCII));

        List<Integer> offsets = new ArrayList<>();
        offsets.add(0);
        for (byte[] obj : objects) {
            offsets.add(out.size());
            out.writeBytes(obj);
        }

        int xrefOffset = out.size();
        out.writeBytes(("xref\n0 " + (objects.size() + 1) + "\n").getBytes(StandardCharsets.US_ASCII));
        out.writeBytes("0000000000 65535 f \n".getBytes(StandardCharsets.US_ASCII));
        for (int i = 1; i < offsets.size(); i++) {
            out.writeBytes(String.format("%010d 00000 n \n", offsets.get(i)).getBytes(StandardCharsets.US_ASCII));
        }

        String trailer = "trailer\n<< /Size " + (objects.size() + 1) + " /Root 1 0 R >>\nstartxref\n" + xrefOffset + "\n%%EOF\n";
        out.writeBytes(trailer.getBytes(StandardCharsets.US_ASCII));
        return out.toByteArray();
    }

    private String escapePdf(String text) {
        if (text == null) return "";
        String ascii = text.replaceAll("[^\\x20-\\x7E]", "?");
        return ascii.replace("\\", "\\\\").replace("(", "\\(").replace(")", "\\)");
    }

    private String str(Object value) {
        return value == null ? "-" : String.valueOf(value);
    }

    private String formatDate(Object value) {
        if (value == null) return "-";
        String s = String.valueOf(value);
        return s.length() > 19 ? s.substring(0, 19).replace('T', ' ') : s;
    }
}
