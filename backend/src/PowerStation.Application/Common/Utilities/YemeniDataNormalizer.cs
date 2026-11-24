namespace PowerStation.Application.Common.Utilities;

public static class YemeniDataNormalizer
{
    private const int StackAllocThreshold = 256;

    public static string NormalizeDigits(string? input) =>
        string.IsNullOrEmpty(input) ? string.Empty : NormalizeDigits(input.AsSpan());

    public static string NormalizeDigits(ReadOnlySpan<char> input)
    {
        if (input.IsEmpty)
        {
            return string.Empty;
        }

        Span<char> buffer = input.Length <= StackAllocThreshold
            ? stackalloc char[input.Length]
            : new char[input.Length];

        for (int i = 0; i < input.Length; i++)
        {
            buffer[i] = NormalizeDigitChar(input[i]);
        }

        return new string(buffer);
    }

    public static string NormalizeYemeniPhone(string? input) =>
        string.IsNullOrWhiteSpace(input) ? string.Empty : NormalizeYemeniPhone(input.AsSpan());

    public static string NormalizeYemeniPhone(ReadOnlySpan<char> input)
    {
        if (input.IsEmpty)
        {
            return string.Empty;
        }

        Span<char> buffer = input.Length <= StackAllocThreshold
            ? stackalloc char[input.Length]
            : new char[input.Length];

        int count = 0;
        for (int i = 0; i < input.Length; i++)
        {
            char normalized = NormalizeDigitChar(input[i]);
            if (char.IsAsciiDigit(normalized))
            {
                buffer[count++] = normalized;
            }
        }

        ReadOnlySpan<char> digits = buffer[..count];

        if (digits.StartsWith("00967") && digits.Length > 5)
        {
            digits = digits[5..];
        }
        else if (digits.StartsWith("967") && digits.Length >= 12)
        {
            digits = digits[3..];
        }

        if (digits.Length == 10 && digits.StartsWith("07"))
        {
            digits = digits[1..];
        }

        return new string(digits);
    }

    public static bool IsValidYemeniPhone(string? input)
    {
        if (string.IsNullOrWhiteSpace(input))
        {
            return false;
        }

        string normalized = NormalizeYemeniPhone(input.AsSpan());
        if (normalized.Length != 9)
        {
            return false;
        }

        return normalized.AsSpan(0, 2) is "77" or "78" or "73" or "71" or "70";
    }

    public static string NormalizeArabicText(string? input) =>
        string.IsNullOrWhiteSpace(input) ? string.Empty : NormalizeArabicText(input.AsSpan());

    public static string NormalizeArabicText(ReadOnlySpan<char> input)
    {
        if (input.IsEmpty)
        {
            return string.Empty;
        }

        Span<char> buffer = input.Length <= StackAllocThreshold
            ? stackalloc char[input.Length]
            : new char[input.Length];

        int count = 0;
        bool previousWasSpace = true;

        for (int i = 0; i < input.Length; i++)
        {
            char ch = NormalizeDigitChar(input[i]);

            // Strip Arabic diacritics (\u064B-\u065F, \u0670) and tatweel (\u0640)
            if (ch is (>= '\u064B' and <= '\u065F') or '\u0670' or '\u0640')
            {
                continue;
            }

            if (char.IsWhiteSpace(ch))
            {
                if (!previousWasSpace)
                {
                    buffer[count++] = ' ';
                    previousWasSpace = true;
                }

                continue;
            }

            buffer[count++] = ch switch
            {
                'أ' or 'إ' or 'آ' => 'ا',
                'ة' => 'ه',
                'ى' => 'ي',
                _ => ch
            };
            previousWasSpace = false;
        }

        if (count > 0 && buffer[count - 1] == ' ')
        {
            count--;
        }

        return count == 0 ? string.Empty : new string(buffer[..count]);
    }

    private static char NormalizeDigitChar(char ch) => ch switch
    {
        >= '\u0660' and <= '\u0669' => (char)('0' + (ch - '\u0660')),
        >= '\u06F0' and <= '\u06F9' => (char)('0' + (ch - '\u06F0')),
        _ => ch
    };
}
