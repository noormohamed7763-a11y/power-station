using FluentAssertions;
using PowerStation.Application.Common.Utilities;

namespace PowerStation.Application.Tests;

public sealed class YemeniDataNormalizerTests
{
    [Theory]
    [InlineData("٠١٢٣٤٥٦٧٨٩", "0123456789")]
    [InlineData("۰۱۲۳۴۵۶۷۸۹", "0123456789")]
    [InlineData("عداد رقم ٧٧١٢٣", "عداد رقم 77123")]
    [InlineData("", "")]
    [InlineData(null, "")]
    public void NormalizeDigits_ShouldConvertEasternArabicAndPersianDigitsToAscii(string? input, string expected)
    {
        YemeniDataNormalizer.NormalizeDigits(input).Should().Be(expected);
    }

    [Theory]
    [InlineData("+967 771-234-567", "771234567", true)]
    [InlineData("00967781234567", "781234567", true)]
    [InlineData("967731234567", "731234567", true)]
    [InlineData("0711234567", "711234567", true)]
    [InlineData("٧٠١٢٣٤٥٦٧", "701234567", true)]
    [InlineData("771234567", "771234567", true)]
    [InlineData("791234567", "791234567", false)]
    [InlineData("7712345", "7712345", false)]
    public void NormalizeAndValidateYemeniPhone_ShouldHandleAllYemeniFormats(
        string input,
        string expectedNormalized,
        bool expectedValid)
    {
        YemeniDataNormalizer.NormalizeYemeniPhone(input).Should().Be(expectedNormalized);
        YemeniDataNormalizer.IsValidYemeniPhone(input).Should().Be(expectedValid);
    }

    [Theory]
    [InlineData("أَحْمَدُ  إِبْرَاهِيمُ   آلُ طَهَ", "احمد ابراهيم ال طه")]
    [InlineData("فاطمة مصطفى علي", "فاطمه مصطفي علي")]
    [InlineData("مـــحـــمـــد   الأهـدل", "محمد الاهدل")]
    [InlineData("   ", "")]
    public void NormalizeArabicText_ShouldStripDiacriticsTatweelAndUnifyLetters(string input, string expected)
    {
        YemeniDataNormalizer.NormalizeArabicText(input).Should().Be(expected);
    }

    [Fact]
    public void Normalizers_ShouldGracefullyHandleLongInputsExceedingStackAllocThreshold()
    {
        string longDigits = new string('٧', 300);
        YemeniDataNormalizer.NormalizeDigits(longDigits).Should().Be(new string('7', 300));

        string longArabic = string.Join("   ", Enumerable.Repeat("أَحْمَدُـفاطمة", 40));
        string expectedArabic = string.Join(' ', Enumerable.Repeat("احمدفاطمه", 40));
        YemeniDataNormalizer.NormalizeArabicText(longArabic).Should().Be(expectedArabic);

        string paddedPhone = new string(' ', 270) + "+967 771-234-567" + new string(' ', 20);
        YemeniDataNormalizer.NormalizeYemeniPhone(paddedPhone).Should().Be("771234567");
    }
}
